import { Global, Module } from '@nestjs/common';
import { S3Client } from '@aws-sdk/client-s3';
import { AppConfig } from '../../config/app-config';
import { MediaController } from './media.controller';
import { MediaService } from './media.service';
import { InMemoryObjectStorage, ObjectStorage, S3ObjectStorage } from './object-storage';

export function s3ClientFor(s3: AppConfig['s3'], endpoint: string | undefined): S3Client {
  return new S3Client({
    region: s3.region,
    endpoint,
    forcePathStyle: s3.forcePathStyle,
    credentials: s3.credentials,
    // The SDK default signs a checksum of an empty body into pre-signed PUT URLs, and
    // S3-compatible stores do not all accept the newer checksum headers.
    requestChecksumCalculation: 'WHEN_REQUIRED',
    responseChecksumValidation: 'WHEN_REQUIRED',
  });
}

/**
 * S3_ENDPOINT (Supabase Storage, LocalStack locally) serves the server's own calls;
 * S3_PUBLIC_ENDPOINT is signed into the URLs given to the phone, which may not reach the internal
 * host. Outside production without S3_ENDPOINT an in-memory store is used (tests, bare host runs).
 */
@Global()
@Module({
  controllers: [MediaController],
  providers: [
    {
      provide: ObjectStorage,
      inject: [AppConfig],
      useFactory: ({ isProduction, s3 }: AppConfig): ObjectStorage => {
        if (!isProduction && !s3.endpoint) return new InMemoryObjectStorage();
        const internal = s3ClientFor(s3, s3.endpoint);
        const publicEndpoint = s3.publicEndpoint ?? s3.endpoint;
        const pub = publicEndpoint === s3.endpoint ? internal : s3ClientFor(s3, publicEndpoint);
        return new S3ObjectStorage(internal, s3.bucket, pub);
      },
    },
    MediaService,
  ],
  exports: [ObjectStorage, MediaService],
})
export class MediaModule {}
