import { EntityManager } from 'typeorm';
import {
  CounterpartyOverrideSyncDataDto,
  MyAccountSyncDataDto,
  PlanTargetsSyncDataDto,
} from '../dto/sync-data.dto';
import { CounterpartyOverride } from '../entities/counterparty-override.entity';
import { MyAccount } from '../entities/my-account.entity';
import { PlanTarget } from '../entities/plan-target.entity';
import { SyncRepository } from '../sync.repository';
import { planTargetProblems } from '../sync.rules';
import { int, str, strOrNull, SyncAdapter, UUID_PATTERN } from './sync-adapter';

export const PLAN_ID = 'plan';

export class PlanTargetsAdapter implements SyncAdapter<PlanTarget> {
  readonly entity = 'plan_targets' as const;
  readonly dataClass = PlanTargetsSyncDataDto;

  constructor(private readonly repo: SyncRepository) {}

  idProblem(id: string): string | null {
    return id === PLAN_ID ? null : 'plan_targets id must be "plan"';
  }

  async loadForUpdate(userId: string, id: string, m: EntityManager) {
    const row = await this.repo.findForUpdate(PlanTarget, { userId, id }, m);
    return row ? { row, ownerId: row.userId } : null;
  }

  dataProblems(_id: string, d: Record<string, unknown>): string[] {
    return planTargetProblems({
      needsPct: int(d, 'needsPct'),
      wantsPct: int(d, 'wantsPct'),
      savingsPct: int(d, 'savingsPct'),
    });
  }

  async dbProblems() {
    return [];
  }

  deleteProblems(): string[] {
    return [];
  }

  build(userId: string, id: string, d: Record<string, unknown>, existing: PlanTarget | null) {
    return Object.assign(new PlanTarget(), existing ?? {}, {
      userId,
      id,
      needsPct: int(d, 'needsPct'),
      wantsPct: int(d, 'wantsPct'),
      savingsPct: int(d, 'savingsPct'),
      deletedAt: null,
    });
  }

  copy(e: PlanTarget) {
    return Object.assign(new PlanTarget(), e);
  }

  save(row: PlanTarget, m: EntityManager) {
    return this.repo.save(PlanTarget, row, m);
  }

  recordId(row: PlanTarget) {
    return row.id;
  }

  toData(p: PlanTarget) {
    return { needsPct: p.needsPct, wantsPct: p.wantsPct, savingsPct: p.savingsPct };
  }

  listChangedSince(userId: string, since: string, limit: number, m: EntityManager) {
    return this.repo.listChangedSince(PlanTarget, userId, since, limit, m);
  }
}

export class MyAccountAdapter implements SyncAdapter<MyAccount> {
  readonly entity = 'my_account' as const;
  readonly dataClass = MyAccountSyncDataDto;

  constructor(private readonly repo: SyncRepository) {}

  idProblem(id: string): string | null {
    return UUID_PATTERN.test(id) ? null : 'my_account id must be a UUID';
  }

  async loadForUpdate(userId: string, id: string, m: EntityManager) {
    const row = await this.repo.findForUpdate(MyAccount, { userId, id }, m);
    return row ? { row, ownerId: row.userId } : null;
  }

  dataProblems(): string[] {
    return [];
  }

  async dbProblems() {
    return [];
  }

  deleteProblems(): string[] {
    return [];
  }

  build(userId: string, id: string, d: Record<string, unknown>, existing: MyAccount | null) {
    return Object.assign(new MyAccount(), existing ?? {}, {
      userId,
      id,
      counterpartyKey: str(d, 'counterpartyKey'),
      label: str(d, 'label'),
      deletedAt: null,
    });
  }

  copy(e: MyAccount) {
    return Object.assign(new MyAccount(), e);
  }

  save(row: MyAccount, m: EntityManager) {
    return this.repo.save(MyAccount, row, m);
  }

  recordId(row: MyAccount) {
    return row.id;
  }

  toData(a: MyAccount) {
    return { counterpartyKey: a.counterpartyKey, label: a.label };
  }

  listChangedSince(userId: string, since: string, limit: number, m: EntityManager) {
    return this.repo.listChangedSince(MyAccount, userId, since, limit, m);
  }
}

/** Sync id of an override is its counterparty key (the drift PK). */
export class CounterpartyOverrideAdapter implements SyncAdapter<CounterpartyOverride> {
  readonly entity = 'counterparty_override' as const;
  readonly dataClass = CounterpartyOverrideSyncDataDto;

  constructor(private readonly repo: SyncRepository) {}

  idProblem(id: string): string | null {
    return id.trim().length > 0 && id.length <= 120
      ? null
      : 'override id must be the counterparty key';
  }

  async loadForUpdate(userId: string, id: string, m: EntityManager) {
    const row = await this.repo.findForUpdate(
      CounterpartyOverride,
      { userId, counterpartyKey: id },
      m,
    );
    return row ? { row, ownerId: row.userId } : null;
  }

  dataProblems(id: string, d: Record<string, unknown>): string[] {
    const key = strOrNull(d, 'counterpartyKey');
    return key !== null && key !== id ? ['counterpartyKey must equal the id'] : [];
  }

  async dbProblems() {
    return [];
  }

  deleteProblems(): string[] {
    return [];
  }

  build(
    userId: string,
    id: string,
    d: Record<string, unknown>,
    existing: CounterpartyOverride | null,
  ) {
    return Object.assign(new CounterpartyOverride(), existing ?? {}, {
      userId,
      counterpartyKey: id,
      class: str(d, 'class'),
      deletedAt: null,
    } as Partial<CounterpartyOverride>);
  }

  copy(e: CounterpartyOverride) {
    return Object.assign(new CounterpartyOverride(), e);
  }

  save(row: CounterpartyOverride, m: EntityManager) {
    return this.repo.save(CounterpartyOverride, row, m);
  }

  recordId(row: CounterpartyOverride) {
    return row.counterpartyKey;
  }

  toData(o: CounterpartyOverride) {
    return { counterpartyKey: o.counterpartyKey, class: o.class };
  }

  listChangedSince(userId: string, since: string, limit: number, m: EntityManager) {
    return this.repo.listChangedSince(CounterpartyOverride, userId, since, limit, m);
  }
}
