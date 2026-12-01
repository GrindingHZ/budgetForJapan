import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager, In, IsNull, Not } from 'typeorm';
import { Device } from './entities/device.entity';

@Injectable()
export class DevicesRepository {
  constructor(private readonly dataSource: DataSource) {}

  transaction<T>(fn: (m: EntityManager) => Promise<T>): Promise<T> {
    return this.dataSource.transaction(fn);
  }

  findById(id: string, m?: EntityManager): Promise<Device | null> {
    return (m ?? this.dataSource.manager).findOne(Device, { where: { id } });
  }

  /** A token moves with the phone: drop it from any other device row first. */
  async releaseToken(fcmToken: string, exceptDeviceId: string, m: EntityManager): Promise<void> {
    await m.delete(Device, { fcmToken, id: Not(exceptDeviceId) });
  }

  save(row: Device, m: EntityManager): Promise<Device> {
    return m.save(Device, row);
  }

  async deleteOwned(userId: string, id: string): Promise<number> {
    const r = await this.dataSource.manager.delete(Device, { id, userId });
    return r.affected ?? 0;
  }

  listTokens(userId: string): Promise<Device[]> {
    return this.dataSource.manager.find(Device, { where: { userId, fcmToken: Not('') } });
  }

  /** Every device with a token of any of the users (push fan-out). */
  listTokensForUsers(userIds: string[]): Promise<Device[]> {
    if (userIds.length === 0) return Promise.resolve([]);
    return this.dataSource.manager.find(Device, {
      where: { userId: In(userIds), fcmToken: Not(IsNull()) },
    });
  }

  /** TC-PSH-03: FCM said the token is dead. The device row stays; push is off until re-registered. */
  async clearToken(fcmToken: string): Promise<number> {
    const r = await this.dataSource.manager.update(Device, { fcmToken }, { fcmToken: null });
    return r.affected ?? 0;
  }
}
