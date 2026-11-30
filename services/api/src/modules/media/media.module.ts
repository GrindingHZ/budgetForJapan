import { Global, Module } from '@nestjs/common';
import { S3Client } from '@aws-sdk/client-s3';
import { AppConfig } from '../../config/app-config';
import { InMemoryObjectStorage, ObjectStorage, S3ObjectStorage } from './object-storage';

/**
 * Storage wiring. S3_ENDPOINT (internal, LocalStack) is used for server-side calls; the
 * public endpoint for URLs given to the phone is added with the presigner in P5 (TR-NET-04).
 */
@Global()
@Module({
  providers: [
    {
      provide: ObjectStorage,
      inject: [AppConfig],
      useFactory: (config: AppConfig): ObjectStorage => {
        if (!config.s3.bucket) return new InMemoryObjectStorage();
        const client = new S3Client({
          region: config.s3.region,
          endpoint: config.s3.endpoint,
          forcePathStyle: config.s3.forcePathStyle,
        });
        return new S3ObjectStorage(client, config.s3.bucket);
      },
    },
  ],
  exports: [ObjectStorage],
})
export class MediaModule {}
