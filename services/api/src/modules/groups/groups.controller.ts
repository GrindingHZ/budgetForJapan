import { Body, Controller, Delete, Get, HttpCode, Param, Patch, Post, Query } from '@nestjs/common';
import {
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { CurrentUser, RequiresProfile } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { IdAndUserIdParamDto, IdParamDto } from '../../common/dto/params.dto';
import { PageQueryDto } from '../../common/pagination/cursor';
import { User } from '../users/entities/user.entity';
import {
  CreateGroupDto,
  CreateJoinRequestDto,
  GroupDto,
  GroupListDto,
  JoinRequestDto,
  JoinRequestPageDto,
  NoticeListDto,
  RenameGroupDto,
} from './dto/groups.dto';
import { GroupsService } from './groups.service';

/** Groups, codes, join requests and removed notices (spec 13.4, BR-GRP-01..05). */
@ApiTags('groups')
@ApiAuthed()
@RequiresProfile()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' })
@Controller()
export class GroupsController {
  constructor(private readonly groups: GroupsService) {}

  @Post('groups')
  @ApiOperation({ operationId: 'createGroup', summary: 'Create a group; you are its owner' })
  @ApiCreatedResponse({ type: GroupDto })
  @ApiErrors({ status: 409, codes: 'GROUP_LIMIT_REACHED' })
  create(@CurrentUser() user: User, @Body() dto: CreateGroupDto): Promise<GroupDto> {
    return this.groups.create(user, dto.name);
  }

  @Get('groups')
  @ApiOperation({ operationId: 'listGroups', summary: 'My groups' })
  @ApiOkResponse({ type: GroupListDto })
  list(@CurrentUser() user: User): Promise<GroupListDto> {
    return this.groups.listMine(user.id);
  }

  @Get('groups/:id')
  @ApiOperation({ operationId: 'getGroup', summary: 'One group with its members (members only)' })
  @ApiOkResponse({ type: GroupDto })
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' })
  get(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<GroupDto> {
    return this.groups.get(user.id, p.id);
  }

  @Patch('groups/:id')
  @ApiOperation({ operationId: 'renameGroup', summary: 'Rename (owner only)' })
  @ApiOkResponse({ type: GroupDto })
  @ApiErrors(
    { status: 403, codes: 'FORBIDDEN (not the owner)' },
    { status: 404, codes: 'NOT_FOUND' },
  )
  rename(
    @CurrentUser() user: User,
    @Param() p: IdParamDto,
    @Body() dto: RenameGroupDto,
  ): Promise<GroupDto> {
    return this.groups.rename(user.id, p.id, dto.name);
  }

  @Post('groups/:id/code')
  @HttpCode(200)
  @ApiOperation({
    operationId: 'newGroupCode',
    summary: 'Make a new group code; the old one stops working (owner only)',
  })
  @ApiOkResponse({ type: GroupDto })
  @ApiErrors(
    { status: 403, codes: 'FORBIDDEN (not the owner)' },
    { status: 404, codes: 'NOT_FOUND' },
  )
  newCode(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<GroupDto> {
    return this.groups.newCode(user.id, p.id);
  }

  @Delete('groups/:id/members/:userId')
  @HttpCode(204)
  @ApiOperation({
    operationId: 'removeGroupMember',
    summary: 'Leave (your own id) or remove a member (owner); empty groups are deleted',
  })
  @ApiNoContentResponse()
  @ApiErrors(
    { status: 403, codes: 'FORBIDDEN (not the owner)' },
    { status: 404, codes: 'NOT_FOUND' },
  )
  async removeMember(@CurrentUser() user: User, @Param() p: IdAndUserIdParamDto): Promise<void> {
    await this.groups.removeMember(user.id, p.id, p.userId);
  }

  @Get('groups/:id/join-requests')
  @ApiOperation({ operationId: 'listJoinRequests', summary: 'Pending join requests (owner only)' })
  @ApiOkResponse({ type: JoinRequestPageDto })
  @ApiErrors(
    { status: 403, codes: 'FORBIDDEN (not the owner)' },
    { status: 404, codes: 'NOT_FOUND' },
  )
  listJoinRequests(
    @CurrentUser() user: User,
    @Param() p: IdParamDto,
    @Query() q: PageQueryDto,
  ): Promise<JoinRequestPageDto> {
    return this.groups.listJoinRequests(user.id, p.id, q.cursor, q.limit);
  }

  @Post('join-requests')
  @ApiOperation({ operationId: 'requestToJoinGroup', summary: 'Ask to join with a group code' })
  @ApiCreatedResponse({ type: JoinRequestDto })
  @ApiErrors(
    { status: 404, codes: 'NOT_FOUND (unknown or replaced code)' },
    { status: 409, codes: 'ALREADY_MEMBER, REQUEST_EXISTS' },
  )
  requestToJoin(
    @CurrentUser() user: User,
    @Body() dto: CreateJoinRequestDto,
  ): Promise<JoinRequestDto> {
    return this.groups.requestToJoin(user, dto.code);
  }

  @Post('join-requests/:id/approve')
  @HttpCode(200)
  @ApiOperation({ operationId: 'approveJoinRequest', summary: 'Approve (owner only)' })
  @ApiOkResponse({ type: JoinRequestDto })
  @ApiErrors(
    { status: 403, codes: 'FORBIDDEN (not the owner)' },
    { status: 404, codes: 'NOT_FOUND' },
    { status: 409, codes: 'GROUP_FULL, GROUP_LIMIT_REACHED, ALREADY_MEMBER' },
    { status: 410, codes: 'REQUEST_EXPIRED' },
  )
  approve(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<JoinRequestDto> {
    return this.groups.approve(user, p.id);
  }

  @Post('join-requests/:id/decline')
  @HttpCode(200)
  @ApiOperation({ operationId: 'declineJoinRequest', summary: 'Decline (owner only)' })
  @ApiOkResponse({ type: JoinRequestDto })
  @ApiErrors(
    { status: 403, codes: 'FORBIDDEN (not the owner)' },
    { status: 404, codes: 'NOT_FOUND' },
  )
  decline(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<JoinRequestDto> {
    return this.groups.decline(user, p.id);
  }

  @Get('me/notices')
  @ApiOperation({
    operationId: 'takeNotices',
    summary: '"You were removed from <group>" notices; each is returned once (BR-GRP-05)',
  })
  @ApiOkResponse({ type: NoticeListDto })
  notices(@CurrentUser() user: User): Promise<NoticeListDto> {
    return this.groups.takeNotices(user.id);
  }
}
