import { Body, Controller, Delete, Get, HttpCode, Patch, Post, Put, Query } from '@nestjs/common';
import { ApiOkResponse, ApiAcceptedResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser, RequiresProfile } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import {
  AccountDeletionDto,
  AccountResetDto,
  FriendCodeDto,
  MeDto,
  SetAvatarDto,
  UpdateMeDto,
  UsernameAvailabilityDto,
  UsernameAvailableQueryDto,
  UserSearchQueryDto,
  UserSearchResultDto,
} from './dto/me.dto';
import {
  NotificationSettingsDto,
  UpdateNotificationSettingsDto,
} from './dto/notification-settings.dto';
import { User } from './entities/user.entity';
import { AccountResetService } from './account-reset.service';
import { NotificationSettingsService } from './notification-settings.service';
import { UsersService } from './users.service';

@ApiTags('users')
@ApiAuthed()
@Controller()
export class UsersController {
  constructor(
    private readonly users: UsersService,
    private readonly settings: NotificationSettingsService,
    private readonly resets: AccountResetService,
  ) {}

  @Get('me')
  @ApiOperation({ operationId: 'getMe', summary: 'Profile, consent and username state' })
  @ApiOkResponse({ type: MeDto })
  getMe(@CurrentUser() user: User): Promise<MeDto> {
    return this.users.toMe(user);
  }

  @Put('me/avatar')
  @RequiresProfile()
  @ApiOperation({
    operationId: 'setAvatar',
    summary:
      'Use an uploaded photo (POST /v1/media/avatar) as the profile photo; the old one is deleted',
  })
  @ApiOkResponse({ type: MeDto })
  @ApiErrors(
    { status: 400, codes: 'VALIDATION_FAILED (not your upload, not uploaded, not JPEG/PNG)' },
    { status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' },
    { status: 413, codes: 'PAYLOAD_TOO_LARGE (over 5 MB)' },
  )
  setAvatar(@CurrentUser() user: User, @Body() dto: SetAvatarDto): Promise<MeDto> {
    return this.users.setAvatar(user, dto.photoKey);
  }

  @Delete('me/avatar')
  @RequiresProfile()
  @ApiOperation({
    operationId: 'removeAvatar',
    summary: 'Remove the profile photo (back to initials); the photo is deleted. Idempotent',
  })
  @ApiOkResponse({ type: MeDto })
  @ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' })
  removeAvatar(@CurrentUser() user: User): Promise<MeDto> {
    return this.users.removeAvatar(user);
  }

  @Patch('me')
  @ApiOperation({
    operationId: 'updateMe',
    summary: 'Set username or display name; give consent (BR-ACC-03/04/05, BR-PRV-01)',
  })
  @ApiOkResponse({ type: MeDto })
  @ApiErrors({ status: 409, codes: 'USERNAME_TAKEN, USERNAME_CHANGE_TOO_SOON' })
  updateMe(@CurrentUser() user: User, @Body() dto: UpdateMeDto): Promise<MeDto> {
    return this.users.updateMe(user, dto);
  }

  @Delete('me')
  @HttpCode(202)
  @ApiOperation({ operationId: 'deleteMe', summary: 'Start account deletion (BR-ACC-08)' })
  @ApiAcceptedResponse({ type: AccountDeletionDto })
  deleteMe(@CurrentUser() user: User): Promise<AccountDeletionDto> {
    return this.users.requestDeletion(user);
  }

  @Post('me/reset')
  @HttpCode(200)
  @ApiOperation({
    operationId: 'resetMyData',
    summary:
      'Developer options: delete all my data (payments, posts, photos, friends, groups, insights, ' +
      'inbox, categories, plan) but keep the account (username, display name, consent)',
  })
  @ApiOkResponse({ type: AccountResetDto })
  resetMyData(@CurrentUser() user: User): Promise<AccountResetDto> {
    return this.resets.reset(user);
  }

  @Get('users/username-available')
  @ApiOperation({ operationId: 'usernameAvailable', summary: 'Live username availability check' })
  @ApiOkResponse({ type: UsernameAvailabilityDto })
  usernameAvailable(
    @CurrentUser() user: User,
    @Query() q: UsernameAvailableQueryDto,
  ): Promise<UsernameAvailabilityDto> {
    return this.users.usernameAvailable(user, q.u);
  }

  @Get('users/search')
  @ApiOperation({
    operationId: 'searchUsers',
    summary: 'Exact username search, ignoring case; hides users who blocked the caller',
  })
  @ApiOkResponse({ type: UserSearchResultDto })
  search(@CurrentUser() user: User, @Query() q: UserSearchQueryDto): Promise<UserSearchResultDto> {
    return this.users.search(user, q.username);
  }

  @Get('me/friend-code')
  @ApiOperation({ operationId: 'getFriendCode', summary: 'Friend code and the link for the QR' })
  @ApiOkResponse({ type: FriendCodeDto })
  friendCode(@CurrentUser() user: User): FriendCodeDto {
    return this.users.friendCode(user);
  }

  @Get('me/notification-settings')
  @ApiOperation({
    operationId: 'getNotificationSettings',
    summary: 'Notification toggles (BR-PSH-01)',
  })
  @ApiOkResponse({ type: NotificationSettingsDto })
  getSettings(@CurrentUser() user: User): Promise<NotificationSettingsDto> {
    return this.settings.get(user.id);
  }

  @Patch('me/notification-settings')
  @ApiOperation({
    operationId: 'updateNotificationSettings',
    summary: 'Change notification toggles',
  })
  @ApiOkResponse({ type: NotificationSettingsDto })
  updateSettings(
    @CurrentUser() user: User,
    @Body() dto: UpdateNotificationSettingsDto,
  ): Promise<NotificationSettingsDto> {
    return this.settings.update(user.id, dto);
  }
}
