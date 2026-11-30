import { Body, Controller, Delete, Get, HttpCode, Param, Post, Query } from '@nestjs/common';
import {
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { CurrentUser, RequiresProfile } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { IdParamDto, UserIdParamDto } from '../../common/dto/params.dto';
import { PageQueryDto } from '../../common/pagination/cursor';
import { User } from '../users/entities/user.entity';
import {
  BlockDto,
  BlockPageDto,
  CreateBlockDto,
  CreateFriendRequestDto,
  FriendPageDto,
  FriendRequestDto,
  FriendRequestListQueryDto,
  FriendRequestPageDto,
} from './dto/friends.dto';
import { FriendsService } from './friends.service';

/** Friends, requests and blocks (spec 13.4, BR-FRD-01..04). */
@ApiTags('friends')
@ApiAuthed()
@RequiresProfile()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' })
@Controller()
export class FriendsController {
  constructor(private readonly friends: FriendsService) {}

  @Post('friend-requests')
  @ApiOperation({
    operationId: 'sendFriendRequest',
    summary:
      'Send a request by username or friend code; if they already asked you, you are friends at once (BR-FRD-01/02)',
  })
  @ApiCreatedResponse({
    type: FriendRequestDto,
    description: 'status pending (direction out), or accepted (direction in) for a mutual request.',
  })
  @ApiErrors(
    { status: 403, codes: 'BLOCKED (you blocked this user)' },
    { status: 404, codes: 'NOT_FOUND (no such user, or they blocked you)' },
    { status: 409, codes: 'ALREADY_FRIENDS, REQUEST_EXISTS, FRIEND_LIMIT_REACHED' },
  )
  send(@CurrentUser() user: User, @Body() dto: CreateFriendRequestDto): Promise<FriendRequestDto> {
    return this.friends.sendRequest(user, dto);
  }

  @Get('friend-requests')
  @ApiOperation({ operationId: 'listFriendRequests', summary: 'Pending requests, in or out' })
  @ApiOkResponse({ type: FriendRequestPageDto })
  list(
    @CurrentUser() user: User,
    @Query() q: FriendRequestListQueryDto,
  ): Promise<FriendRequestPageDto> {
    return this.friends.listRequests(user.id, q.direction, q.cursor, q.limit);
  }

  @Post('friend-requests/:id/accept')
  @HttpCode(200)
  @ApiOperation({ operationId: 'acceptFriendRequest', summary: 'Accept a received request' })
  @ApiOkResponse({ type: FriendRequestDto })
  @ApiErrors(
    { status: 404, codes: 'NOT_FOUND' },
    { status: 409, codes: 'FRIEND_LIMIT_REACHED' },
    { status: 410, codes: 'REQUEST_EXPIRED' },
  )
  accept(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<FriendRequestDto> {
    return this.friends.accept(user, p.id);
  }

  @Post('friend-requests/:id/decline')
  @HttpCode(200)
  @ApiOperation({ operationId: 'declineFriendRequest', summary: 'Decline a received request' })
  @ApiOkResponse({ type: FriendRequestDto })
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' }, { status: 410, codes: 'REQUEST_EXPIRED' })
  decline(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<FriendRequestDto> {
    return this.friends.decline(user, p.id);
  }

  @Delete('friend-requests/:id')
  @HttpCode(204)
  @ApiOperation({ operationId: 'cancelFriendRequest', summary: 'Cancel your own pending request' })
  @ApiNoContentResponse()
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' })
  async cancel(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<void> {
    await this.friends.cancel(user, p.id);
  }

  @Get('friends')
  @ApiOperation({ operationId: 'listFriends', summary: 'Friend list, by display name' })
  @ApiOkResponse({ type: FriendPageDto })
  listFriends(@CurrentUser() user: User, @Query() q: PageQueryDto): Promise<FriendPageDto> {
    return this.friends.listFriends(user.id, q.cursor, q.limit);
  }

  @Delete('friends/:userId')
  @HttpCode(204)
  @ApiOperation({
    operationId: 'removeFriend',
    summary: 'Remove a friend, no notice to them (BR-FRD-03)',
  })
  @ApiNoContentResponse()
  async removeFriend(@CurrentUser() user: User, @Param() p: UserIdParamDto): Promise<void> {
    await this.friends.removeFriend(user.id, p.userId);
  }

  @Get('blocks')
  @ApiOperation({ operationId: 'listBlocks', summary: 'Users you blocked' })
  @ApiOkResponse({ type: BlockPageDto })
  listBlocks(@CurrentUser() user: User, @Query() q: PageQueryDto): Promise<BlockPageDto> {
    return this.friends.listBlocks(user.id, q.cursor, q.limit);
  }

  @Post('blocks')
  @ApiOperation({
    operationId: 'blockUser',
    summary: 'Block a user: removes the friendship and pending requests (BR-FRD-04)',
  })
  @ApiCreatedResponse({ type: BlockDto })
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' })
  block(@CurrentUser() user: User, @Body() dto: CreateBlockDto): Promise<BlockDto> {
    return this.friends.block(user, dto.userId);
  }

  @Delete('blocks/:userId')
  @HttpCode(204)
  @ApiOperation({ operationId: 'unblockUser', summary: 'Unblock a user' })
  @ApiNoContentResponse()
  async unblock(@CurrentUser() user: User, @Param() p: UserIdParamDto): Promise<void> {
    await this.friends.unblock(user.id, p.userId);
  }
}
