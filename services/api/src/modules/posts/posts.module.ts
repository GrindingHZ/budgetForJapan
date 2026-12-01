import { Module } from '@nestjs/common';
import { CategoriesModule } from '../categories/categories.module';
import { FriendsModule } from '../friends/friends.module';
import { GroupsModule } from '../groups/groups.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { PaymentsModule } from '../payments/payments.module';
import { PostsController } from './posts.controller';
import { PostsRepository } from './posts.repository';
import { PostsService } from './posts.service';

/** MediaService comes from the global MediaModule. */
@Module({
  imports: [PaymentsModule, CategoriesModule, FriendsModule, GroupsModule, NotificationsModule],
  controllers: [PostsController],
  providers: [PostsRepository, PostsService],
  exports: [PostsService],
})
export class PostsModule {}
