import { Body, Controller, Post } from '@nestjs/common';
import { ApiCreatedResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser, RequiresProfile } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { User } from '../users/entities/user.entity';
import { CreatePostPhotoUploadDto, PostPhotoUploadDto } from './dto/media.dto';
import { MediaService } from './media.service';

@ApiTags('media')
@ApiAuthed()
@RequiresProfile()
@Controller('media')
export class MediaController {
  constructor(private readonly media: MediaService) {}

  @Post('post-photo')
  @ApiOperation({
    operationId: 'createPostPhotoUpload',
    summary: 'Pre-signed PUT for one post photo: JPEG/PNG, ≤ 5 MB, valid 15 min (TR-MED-01)',
  })
  @ApiCreatedResponse({ type: PostPhotoUploadDto })
  @ApiErrors(
    { status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' },
    { status: 413, codes: 'PAYLOAD_TOO_LARGE (over 5 MB)' },
  )
  create(
    @CurrentUser() user: User,
    @Body() dto: CreatePostPhotoUploadDto,
  ): Promise<PostPhotoUploadDto> {
    return this.media.createPostPhotoUpload(user.id, dto);
  }

  @Post('avatar')
  @ApiOperation({
    operationId: 'createAvatarUpload',
    summary:
      'Pre-signed PUT for a profile photo: JPEG/PNG, ≤ 5 MB, valid 15 min; then PUT /v1/me/avatar',
  })
  @ApiCreatedResponse({ type: PostPhotoUploadDto })
  @ApiErrors(
    { status: 403, codes: 'CONSENT_REQUIRED, USERNAME_REQUIRED' },
    { status: 413, codes: 'PAYLOAD_TOO_LARGE (over 5 MB)' },
  )
  createAvatar(
    @CurrentUser() user: User,
    @Body() dto: CreatePostPhotoUploadDto,
  ): Promise<PostPhotoUploadDto> {
    return this.media.createAvatarUpload(user.id, dto);
  }
}
