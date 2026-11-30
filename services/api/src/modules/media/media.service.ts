import { Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { AppError } from '../../common/errors/app-error';
import { CreatePostPhotoUploadDto, PostPhotoUploadDto } from './dto/media.dto';
import {
  isPostPhotoType,
  ORPHAN_TAGS,
  photoKeyProblem,
  POST_PHOTO_MAX_BYTES,
  POST_PHOTO_MIN_BYTES,
  postPhotoKey,
  storedPhotoProblem,
  UPLOAD_URL_SECONDS,
  uploadProblem,
  VIEW_URL_SECONDS,
} from './media.rules';
import { ObjectStorage } from './object-storage';

/** Post photos: pre-signed upload, HeadObject verification, view links, deletes (13.9). */
@Injectable()
export class MediaService {
  constructor(private readonly storage: ObjectStorage) {}

  /** POST /v1/media/post-photo (TR-MED-01). */
  async createPostPhotoUpload(
    userId: string,
    dto: CreatePostPhotoUploadDto,
  ): Promise<PostPhotoUploadDto> {
    const problem = uploadProblem(dto.contentType, dto.sizeBytes);
    if (problem === 'too_large') {
      throw new AppError('PAYLOAD_TOO_LARGE', 'Photos must be 5 MB or less.', {
        maxBytes: POST_PHOTO_MAX_BYTES,
      });
    }
    if (problem || !isPostPhotoType(dto.contentType)) {
      throw AppError.validation('Send a JPEG or PNG photo.', { field: 'contentType' });
    }
    const key = postPhotoKey(userId, randomUUID(), dto.contentType);
    const post = await this.storage.createPresignedPost({
      key,
      contentType: dto.contentType,
      minBytes: POST_PHOTO_MIN_BYTES,
      maxBytes: POST_PHOTO_MAX_BYTES,
      expiresInSec: UPLOAD_URL_SECONDS,
      tags: { ...ORPHAN_TAGS },
    });
    return {
      key,
      url: post.url,
      fields: post.fields,
      expiresAt: post.expiresAt.toISOString(),
      maxBytes: POST_PHOTO_MAX_BYTES,
    };
  }

  /**
   * TR-MED-01: before a post uses photoKey, HeadObject must show the object exists under the
   * caller's prefix with an allowed size and type (TC-PST-07).
   */
  async verifyPostPhoto(userId: string, key: string): Promise<void> {
    const keyProblem = photoKeyProblem(userId, key);
    if (keyProblem) {
      throw AppError.validation('photoKey is not one of your uploads.', {
        field: 'photoKey',
        reason: keyProblem,
      });
    }
    const problem = storedPhotoProblem(key, await this.storage.head(key));
    if (problem === 'too_large') {
      throw new AppError('PAYLOAD_TOO_LARGE', 'Photos must be 5 MB or less.', {
        field: 'photoKey',
      });
    }
    if (problem) {
      throw AppError.validation(
        problem === 'missing' ? 'The photo was not uploaded.' : 'The photo must be a JPEG or PNG.',
        { field: 'photoKey', reason: problem },
      );
    }
  }

  /** The post now uses the photo: drop the orphan tag so the lifecycle rule keeps it. */
  markPhotoUsed(key: string): Promise<void> {
    return this.storage.removeTags(key);
  }

  /** Pre-signed GET, 60 minutes (TR-FED-02). */
  photoUrl(key: string): Promise<string> {
    return this.storage.presignGet(key, VIEW_URL_SECONDS);
  }

  deletePhoto(key: string): Promise<void> {
    return this.storage.deleteObject(key);
  }
}
