import { Global, Logger, Module } from '@nestjs/common';
import { AppConfig } from '../../../config/app-config';
import {
  ClerkGateway,
  ClerkTokenVerifier,
  FakeClerkGateway,
  RealClerkGateway,
  RejectingTokenVerifier,
  TokenVerifier,
} from './clerk.gateway';

@Global()
@Module({
  providers: [
    {
      provide: ClerkGateway,
      inject: [AppConfig],
      useFactory: (config: AppConfig): ClerkGateway =>
        config.clerk.secretKey
          ? new RealClerkGateway(config.clerk.secretKey)
          : new FakeClerkGateway(),
    },
    {
      provide: TokenVerifier,
      inject: [AppConfig],
      useFactory: (config: AppConfig): TokenVerifier => {
        if (config.devAuth) return new RejectingTokenVerifier();
        if (!config.hasClerkKey) {
          new Logger('ClerkModule').warn(
            'CLERK_SECRET_KEY is not set: every authenticated request gets 401',
          );
          return new RejectingTokenVerifier();
        }
        return new ClerkTokenVerifier({
          jwtKey: config.clerk.jwtKey,
          secretKey: config.clerk.secretKey,
          authorizedParties: config.clerk.authorizedParties,
        });
      },
    },
  ],
  exports: [ClerkGateway, TokenVerifier],
})
export class ClerkModule {}
