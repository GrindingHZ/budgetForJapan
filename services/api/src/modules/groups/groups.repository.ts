import { Injectable } from '@nestjs/common';
import { DataSource, EntityManager } from 'typeorm';
import { GroupMember } from './entities/group-member.entity';
import { Group } from './entities/group.entity';

@Injectable()
export class GroupsRepository {
  constructor(private readonly dataSource: DataSource) {}

  private m(manager?: EntityManager): EntityManager {
    return manager ?? this.dataSource.manager;
  }

  listOwnedForUpdate(ownerId: string, manager: EntityManager): Promise<Group[]> {
    return manager.find(Group, { where: { ownerId }, lock: { mode: 'pessimistic_write' } });
  }

  listMembers(groupId: string, manager?: EntityManager): Promise<GroupMember[]> {
    return this.m(manager).find(GroupMember, { where: { groupId } });
  }

  async setOwner(groupId: string, ownerId: string, manager: EntityManager): Promise<void> {
    await manager.update(Group, { id: groupId }, { ownerId });
  }

  async deleteGroup(groupId: string, manager: EntityManager): Promise<void> {
    await manager.delete(Group, { id: groupId });
  }
}
