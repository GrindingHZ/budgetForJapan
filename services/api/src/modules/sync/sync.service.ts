import { Injectable, Logger } from '@nestjs/common';
import { plainToInstance } from 'class-transformer';
import { validateSync } from 'class-validator';
import { EntityManager } from 'typeorm';
import { AppError } from '../../common/errors/app-error';
import { flattenValidationErrors } from '../../common/errors/validation';
import { addDays } from '../../common/time/time.rules';
import { Clock } from '../../common/time/clock';
import { SyncedEntity } from '../../database/base.entity';
import { CategoriesService } from '../categories/categories.service';
import { PaymentsService } from '../payments/payments.service';
import { CrowdDirectoryService } from '../suggestions/crowd-directory.service';
import { User } from '../users/entities/user.entity';
import { CategoryAdapter } from './adapters/category.adapter';
import {
  CounterpartyOverrideAdapter,
  MyAccountAdapter,
  PlanTargetsAdapter,
} from './adapters/owned.adapters';
import { PaymentAdapter } from './adapters/payment.adapter';
import { SyncAdapter } from './adapters/sync-adapter';
import {
  SyncChangeDto,
  SyncPullQueryDto,
  SyncPullResponseDto,
  SyncPushDto,
  SyncPushResponseDto,
  SyncRecordDto,
  SyncResultDto,
} from './dto/sync.dto';
import { SyncRepository } from './sync.repository';
import {
  clampUpdatedAt,
  decideLww,
  formatCursor,
  mergeChanges,
  needsFullResync,
  parseCursor,
  PULL_MAX_LIMIT,
  SyncEntityName,
  TOMBSTONE_RETENTION_DAYS,
} from './sync.rules';

/** Server half of sync (spec 13.6): push with LWW per change, pull by change_seq. */
@Injectable()
export class SyncService {
  private readonly logger = new Logger(SyncService.name);
  private readonly adapters: Record<SyncEntityName, SyncAdapter>;

  constructor(
    private readonly repo: SyncRepository,
    private readonly clock: Clock,
    payments: PaymentsService,
    categories: CategoriesService,
    crowd: CrowdDirectoryService,
  ) {
    this.adapters = {
      payment: new PaymentAdapter(payments, categories, crowd),
      category: new CategoryAdapter(categories, payments, crowd),
      plan_targets: new PlanTargetsAdapter(repo),
      my_account: new MyAccountAdapter(repo),
      counterparty_override: new CounterpartyOverrideAdapter(repo),
    };
  }

  /**
   * TR-SYN-10: one transaction, one savepoint per change. A failed change rolls back to its
   * savepoint and is reported as rejected; the others still apply.
   */
  async push(user: User, dto: SyncPushDto): Promise<SyncPushResponseDto> {
    const now = this.clock.now();
    const qr = this.repo.dataSourceRef.createQueryRunner();
    await qr.connect();
    await qr.startTransaction();
    const results: SyncResultDto[] = [];
    try {
      await this.repo.lockUser(user.id, qr.manager);
      for (const change of dto.changes) {
        await qr.query('SAVEPOINT sync_change');
        try {
          results.push(await this.applyChange(user.id, dto.deviceId, change, now, qr.manager));
          await qr.query('RELEASE SAVEPOINT sync_change');
        } catch (err) {
          await qr.query('ROLLBACK TO SAVEPOINT sync_change');
          results.push(this.rejected(change, err));
        }
      }
      await qr.commitTransaction();
    } catch (err) {
      await qr.rollbackTransaction();
      throw err;
    } finally {
      await qr.release();
    }
    return { results };
  }

  private rejected(change: SyncChangeDto, err: unknown): SyncResultDto {
    const appErr =
      err instanceof AppError ? err : new AppError('INTERNAL', 'This change could not be saved.');
    if (!(err instanceof AppError)) {
      this.logger.error(
        { entity: change.entity, err: err instanceof Error ? err.message : String(err) },
        'Sync change failed',
      );
    }
    return {
      id: change.id,
      entity: change.entity,
      status: 'rejected',
      serverVersion: null,
      record: null,
      error: { code: appErr.code, message: appErr.message, details: appErr.details },
    };
  }

  async applyChange(
    userId: string,
    deviceId: string,
    change: SyncChangeDto,
    now: Date,
    m: EntityManager,
  ): Promise<SyncResultDto> {
    const adapter = this.adapters[change.entity];
    const base = { id: change.id, entity: change.entity };

    const idProblem = adapter.idProblem(change.id);
    if (idProblem)
      throw AppError.validation('This change is not valid.', { problems: [idProblem] });

    let data: Record<string, unknown> = {};
    if (change.op === 'upsert') {
      data = this.validateData(adapter, change);
    } else {
      const problems = adapter.deleteProblems(change.id);
      if (problems.length) throw AppError.validation('This change is not valid.', { problems });
    }

    const updatedAt = clampUpdatedAt(new Date(change.updatedAt), now);
    const loaded = await adapter.loadForUpdate(userId, change.id, m);
    if (loaded && loaded.ownerId !== userId) {
      // TR-API-02: the same id with a different owner.
      throw new AppError('ID_CONFLICT', 'This id belongs to another record.');
    }
    const existing = loaded?.row ?? null;

    if (change.op === 'delete' && existing === null) {
      // Created and deleted offline: nothing to store.
      return { ...base, status: 'applied', serverVersion: null };
    }

    const decision = decideLww(existing, { updatedAt, deviceId });
    if (decision === 'same' && existing) {
      return { ...base, status: 'applied', serverVersion: existing.version };
    }
    if (decision === 'stale' && existing) {
      return {
        ...base,
        status: 'stale',
        serverVersion: existing.version,
        record: this.toRecord(adapter, existing),
      };
    }

    if (change.op === 'upsert') {
      const problems = await adapter.dbProblems(userId, change.id, data, existing, m);
      if (problems.length) throw AppError.validation('This change is not valid.', { problems });
    }

    const before = existing ? adapter.copy(existing) : null;
    const row =
      change.op === 'upsert'
        ? adapter.build(userId, change.id, data, existing)
        : Object.assign(adapter.copy(existing as SyncedEntity), { deletedAt: updatedAt });
    row.clientUpdatedAt = updatedAt;
    row.deviceId = deviceId;
    row.version = existing ? existing.version + 1 : 1;
    row.changeSeq = await this.repo.nextChangeSeq(m);
    const saved = await adapter.save(row, m);
    if (adapter.afterWrite) await adapter.afterWrite(userId, before, saved, m);
    return { ...base, status: 'applied', serverVersion: saved.version };
  }

  private validateData(adapter: SyncAdapter, change: SyncChangeDto): Record<string, unknown> {
    if (!change.data) {
      throw AppError.validation('This change is not valid.', {
        problems: ['data is required for upsert'],
      });
    }
    const instance = plainToInstance(adapter.dataClass, change.data);
    const errors = validateSync(instance, { whitelist: true, forbidNonWhitelisted: false });
    if (errors.length) {
      throw AppError.validation('This change is not valid.', {
        fields: flattenValidationErrors(errors),
      });
    }
    const data = instance as Record<string, unknown>;
    const problems = adapter.dataProblems(change.id, data);
    if (problems.length) throw AppError.validation('This change is not valid.', { problems });
    return data;
  }

  /** TR-SYN-13 in one REPEATABLE READ snapshot, so no change is skipped between tables. */
  async pull(user: User, q: SyncPullQueryDto): Promise<SyncPullResponseDto> {
    const cursor = parseCursor(q.since);
    const limit = q.limit ?? PULL_MAX_LIMIT;
    const ds = this.repo.dataSourceRef;
    return ds.manager.transaction('REPEATABLE READ', async (m) => {
      const watermark = await this.repo.watermarkOf(user.id, m);
      if (needsFullResync(cursor, watermark)) {
        // TR-SYN-06 / TC-SYN-11.
        return { changes: [], nextCursor: '0', hasMore: false, fullResync: true };
      }
      const since = cursor.seq.toString();
      const lists: { changeSeq: string; record: SyncRecordDto }[][] = [];
      for (const adapter of Object.values(this.adapters)) {
        const rows = await adapter.listChangedSince(user.id, since, limit + 1, m);
        lists.push(
          rows.map((row) => ({ changeSeq: row.changeSeq, record: this.toRecord(adapter, row) })),
        );
      }
      const { items, hasMore } = mergeChanges(lists, limit);
      const last = items[items.length - 1];
      const lastSeq = last ? BigInt(last.changeSeq) : cursor.seq;
      // A cursor that already acknowledged a watermark keeps it.
      const ack = watermark ?? (cursor.ack > 0n ? cursor.ack : null);
      return {
        changes: items.map((i) => i.record),
        nextCursor: formatCursor(lastSeq, ack),
        hasMore,
        fullResync: false,
      };
    });
  }

  toRecord(adapter: SyncAdapter, row: SyncedEntity): SyncRecordDto {
    return {
      entity: adapter.entity,
      id: adapter.recordId(row),
      updatedAt: row.clientUpdatedAt.toISOString(),
      deletedAt: row.deletedAt?.toISOString() ?? null,
      version: row.version,
      changeSeq: String(row.changeSeq),
      data: adapter.toData(row),
    };
  }

  /** cleanup-daily: purge tombstones older than 90 days (TR-SYN-06). */
  purgeTombstones(now: Date = this.clock.now()): Promise<Record<string, number>> {
    return this.repo.purgeTombstones(addDays(now, -TOMBSTONE_RETENTION_DAYS));
  }
}
