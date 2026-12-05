import { Module } from '@nestjs/common';
import { CaptureModule } from '../capture/capture.module';
import { CategoriesModule } from '../categories/categories.module';
import { GroupsModule } from '../groups/groups.module';
import { SuggestionsModule } from '../suggestions/suggestions.module';
import { AccountDeletionService } from './account-deletion.service';
import { AccountResetService } from './account-reset.service';
import { NotificationSettingsService } from './notification-settings.service';
import { UsersController } from './users.controller';
import { UsersRepository } from './users.repository';
import { UsersService } from './users.service';

@Module({
  imports: [CaptureModule, CategoriesModule, GroupsModule, SuggestionsModule],
  controllers: [UsersController],
  providers: [
    UsersRepository,
    UsersService,
    NotificationSettingsService,
    AccountDeletionService,
    AccountResetService,
  ],
  exports: [UsersService, NotificationSettingsService, AccountDeletionService],
})
export class UsersModule {}
