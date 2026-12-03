import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Post,
  Put,
  Query,
  Res,
} from '@nestjs/common';
import {
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import type { Response } from 'express';
import { CurrentUser, RequiresProfile } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { IdParamDto } from '../../common/dto/params.dto';
import { PageQueryDto } from '../../common/pagination/cursor';
import { User } from '../users/entities/user.entity';
import {
  CreatePostDto,
  FeedPageDto,
  MyPostsQueryDto,
  PostDto,
  PutReactionDto,
  ReactionStateDto,
  ReactorPageDto,
} from './dto/posts.dto';
import { PostsService } from './posts.service';

/** Posts, feed and reactions (spec 13.4, 13.8, BR-PST, BR-REA). */
@ApiTags('posts')
@ApiAuthed()
@RequiresProfile()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' })
@Controller()
export class PostsController {
  constructor(private readonly posts: PostsService) {}

  @Post('posts')
  @ApiOperation({
    operationId: 'createPost',
    summary:
      'Share a synced payment as a post (snapshot); a repeated identical create returns 200 (TR-API-02)',
  })
  @ApiCreatedResponse({ type: PostDto })
  @ApiOkResponse({ type: PostDto, description: 'Same id and same body as an earlier create.' })
  @ApiErrors(
    { status: 404, codes: 'NOT_FOUND (a group you are not in)' },
    { status: 409, codes: 'PAYMENT_NOT_SYNCED, ID_CONFLICT' },
    { status: 413, codes: 'PAYLOAD_TOO_LARGE (photo over 5 MB)' },
  )
  async create(
    @CurrentUser() user: User,
    @Body() dto: CreatePostDto,
    @Res({ passthrough: true }) res: Response,
  ): Promise<PostDto> {
    const result = await this.posts.create(user, dto);
    res.status(result.created ? 201 : 200);
    return result.post;
  }

  @Get('feed')
  @ApiOperation({
    operationId: 'getFeed',
    summary:
      'Visible posts of the last 24 hours, newest first, each once (BR-PST-06/07, TR-FED-01)',
  })
  @ApiOkResponse({ type: FeedPageDto })
  feed(@CurrentUser() user: User, @Query() q: PageQueryDto): Promise<FeedPageDto> {
    return this.posts.feed(user.id, q.cursor, q.limit);
  }

  @Get('me/posts')
  @ApiOperation({
    operationId: 'getMyPosts',
    summary:
      'Your own posts, newest first, with their audience: live (under 24 h) or archived; paged like the feed',
  })
  @ApiOkResponse({ type: FeedPageDto })
  myPosts(@CurrentUser() user: User, @Query() q: MyPostsQueryDto): Promise<FeedPageDto> {
    return this.posts.myPosts(user.id, q.state ?? 'live', q.cursor, q.limit);
  }

  @Get('posts/:id')
  @ApiOperation({
    operationId: 'getPost',
    summary: 'One post (404 when not visible; after 24 hours only the author sees it, TR-FED-03)',
  })
  @ApiOkResponse({ type: PostDto })
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' })
  get(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<PostDto> {
    return this.posts.get(user.id, p.id);
  }

  @Delete('posts/:id')
  @HttpCode(204)
  @ApiOperation({
    operationId: 'deletePost',
    summary: 'Delete your post; it disappears for everyone and its photo is deleted',
  })
  @ApiNoContentResponse()
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' })
  async delete(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<void> {
    await this.posts.delete(user.id, p.id);
  }

  @Put('posts/:id/reaction')
  @ApiOperation({
    operationId: 'putReaction',
    summary: 'Set or replace your one reaction (BR-REA-01); the same kind again changes nothing',
  })
  @ApiOkResponse({ type: ReactionStateDto })
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' })
  react(
    @CurrentUser() user: User,
    @Param() p: IdParamDto,
    @Body() dto: PutReactionDto,
  ): Promise<ReactionStateDto> {
    return this.posts.react(user, p.id, dto.kind);
  }

  @Delete('posts/:id/reaction')
  @ApiOperation({ operationId: 'deleteReaction', summary: 'Remove your reaction' })
  @ApiOkResponse({ type: ReactionStateDto })
  @ApiErrors({ status: 404, codes: 'NOT_FOUND' })
  unreact(@CurrentUser() user: User, @Param() p: IdParamDto): Promise<ReactionStateDto> {
    return this.posts.unreact(user.id, p.id);
  }

  @Get('posts/:id/reactions')
  @ApiOperation({
    operationId: 'listReactions',
    summary: 'Who reacted (author only, BR-REA-02)',
  })
  @ApiOkResponse({ type: ReactorPageDto })
  @ApiErrors(
    { status: 403, codes: 'FORBIDDEN (not the author)' },
    { status: 404, codes: 'NOT_FOUND' },
  )
  reactors(
    @CurrentUser() user: User,
    @Param() p: IdParamDto,
    @Query() q: PageQueryDto,
  ): Promise<ReactorPageDto> {
    return this.posts.reactors(user.id, p.id, q.cursor, q.limit);
  }
}
