import { Global, Module } from '@nestjs/common';
import { S3Client } from '@aws-sdk/client-s3';
import { AppConfig } from '../../config/app-config';
import { MediaController } from './media.controller';
import { MediaService } from './media.service';
import { InMemoryObjectStorage, ObjectStorage, S3ObjectStorage } from './object-storage';

/**
 * Storage wiring (spec 13.9). S3_ENDPOINT (internal, LocalStack) is used for server-side calls
 * (HeadObject, tagging, deletes); S3_PUBLIC_ENDPOINT is signed into the URLs given to the phone
 * (TR-NET-04). Without S3_BUCKET an in-memory store is used (tests).
 */
@Global()
@Module({
  controllers: [MediaController],
  providers: [
    {
      provide: ObjectStorage,
      inject: [AppConfig],
      useFactory: (config: AppConfig): ObjectStorage => {
        if (!config.s3.bucket) return new InMemoryObjectStorage();
        const make = (endpoint: string | undefined) =>
          new S3Client({
            region: config.s3.region,
            endpoint,
            forcePathStyle: config.s3.forcePathStyle,
          });
        const internal = make(config.s3.endpoint);
        const publicEndpoint = config.s3.publicEndpoint ?? config.s3.endpoint;
        const pub = publicEndpoint === config.s3.endpoint ? internal : make(publicEndpoint);
        return new S3ObjectStorage(internal, config.s3.bucket, pub);
      },
    },
    MediaService,
  ],
  exports: [ObjectStorage, MediaService],
})
export class MediaModule {}
