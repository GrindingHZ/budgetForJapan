import { Global, Module } from '@nestjs/common';
import { S3Client } from '@aws-sdk/client-s3';
import { AppConfig } from '../../config/app-config';
import { MediaController } from './media.controller';
import { MediaService } from './media.service';
import { InMemoryObjectStorage, ObjectStorage, S3ObjectStorage } from './object-storage';

/**
 * S3_ENDPOINT (LocalStack) serves the server's own calls; S3_PUBLIC_ENDPOINT is signed into the
 * URLs given to the phone, which cannot reach the internal host. Outside production without
 * S3_ENDPOINT there is no S3 to talk to, so an in-memory store is used (tests, bare host runs).
 */
@Global()
@Module({
  controllers: [MediaController],
  providers: [
    {
      provide: ObjectStorage,
      inject: [AppConfig],
      useFactory: (config: AppConfig): ObjectStorage => {
        if (!config.isProduction && !config.s3.endpoint) return new InMemoryObjectStorage();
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
