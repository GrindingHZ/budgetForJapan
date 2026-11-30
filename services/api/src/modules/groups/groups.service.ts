import { Injectable } from '@nestjs/common';
import { EntityManager } from 'typeorm';
import { pickNextOwner } from './groups.rules';
import { GroupsRepository } from './groups.repository';

export interface OwnershipHandOver {
  transferred: { groupId: string; newOwnerId: string }[];
  deleted: string[];
}

/** Group services. P5 adds create / join / leave; account deletion uses handOverOwnedGroups. */
@Injectable()
export class GroupsService {
  constructor(private readonly repo: GroupsRepository) {}

  /**
   * BR-ACC-08: groups the user owned pass to the longest-standing member, or are deleted when
   * nobody else is in them. Runs in the caller's transaction.
   */
  async handOverOwnedGroups(userId: string, manager: EntityManager): Promise<OwnershipHandOver> {
    const result: OwnershipHandOver = { transferred: [], deleted: [] };
    for (const group of await this.repo.listOwnedForUpdate(userId, manager)) {
      const members = await this.repo.listMembers(group.id, manager);
      const next = pickNextOwner(members, userId);
      if (next) {
        await this.repo.setOwner(group.id, next, manager);
        result.transferred.push({ groupId: group.id, newOwnerId: next });
      } else {
        await this.repo.deleteGroup(group.id, manager);
        result.deleted.push(group.id);
      }
    }
    return result;
  }
}
