import { Injectable } from '@nestjs/common';
import { Clock } from '../../common/time/clock';
import { DeviceDto, PutDeviceDto } from './dto/device.dto';
import { Device } from './entities/device.entity';
import { DevicesRepository } from './devices.repository';

/** FCM token registry (TR-PSH-10). The notifications module (P5) reads tokens from here. */
@Injectable()
export class DevicesService {
  constructor(
    private readonly repo: DevicesRepository,
    private readonly clock: Clock,
  ) {}

  /**
   * PUT /v1/devices/{deviceId}: register or update. The device row belongs to the user who
   * signed in last on that phone.
   */
  async put(userId: string, deviceId: string, dto: PutDeviceDto): Promise<DeviceDto> {
    const now = this.clock.now();
    const saved = await this.repo.transaction(async (m) => {
      const existing = await this.repo.findById(deviceId, m);
      const sameUser = existing?.userId === userId;
      // Omitted token: keep it for the same user; a phone that changed user starts without one.
      const fcmToken =
        dto.fcmToken !== undefined ? dto.fcmToken : sameUser ? (existing?.fcmToken ?? null) : null;
      if (fcmToken) await this.repo.releaseToken(fcmToken, deviceId, m);
      const row = Object.assign(existing ?? new Device(), {
        id: deviceId,
        userId,
        fcmToken,
        appVersion: dto.appVersion ?? existing?.appVersion ?? null,
        lastSeenAt: now,
      });
      return this.repo.save(row, m);
    });
    return this.toDto(saved);
  }

  /** DELETE /v1/devices/{deviceId} on sign out. Idempotent; never touches another user's row. */
  async remove(userId: string, deviceId: string): Promise<void> {
    await this.repo.deleteOwned(userId, deviceId);
  }

  async tokensFor(userId: string): Promise<string[]> {
    const rows = await this.repo.listTokens(userId);
    return rows.flatMap((r) => (r.fcmToken ? [r.fcmToken] : []));
  }

  /** Tokens of several users for one push fan-out (notifications module). */
  async tokensForUsers(userIds: string[]): Promise<{ userId: string; token: string }[]> {
    const rows = await this.repo.listTokensForUsers([...new Set(userIds)]);
    return rows.flatMap((r) => (r.fcmToken ? [{ userId: r.userId, token: r.fcmToken }] : []));
  }

  /** Removes a token FCM reported as invalid (TC-PSH-03). */
  async removeToken(fcmToken: string): Promise<number> {
    return this.repo.clearToken(fcmToken);
  }

  toDto(d: Device): DeviceDto {
    return {
      deviceId: d.id,
      pushEnabled: d.fcmToken !== null,
      appVersion: d.appVersion,
      lastSeenAt: d.lastSeenAt.toISOString(),
    };
  }
}
