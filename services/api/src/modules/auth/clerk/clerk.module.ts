import { Global, Module } from '@nestjs/common';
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
      useFactory: (config: AppConfig): TokenVerifier =>
        config.authMode === 'clerk'
          ? new ClerkTokenVerifier({
              jwtKey: config.clerk.jwtKey,
              secretKey: config.clerk.secretKey,
              authorizedParties: config.clerk.authorizedParties,
            })
          : new RejectingTokenVerifier(),
    },
  ],
  exports: [ClerkGateway, TokenVerifier],
})
export class ClerkModule {}
