import { Module } from '@nestjs/common';
import { UsersModule } from '../users/users.module';
import { DevController } from './dev.controller';

/** Only imported when AppConfig.isDevAuth (see AppModule.register). */
@Module({ imports: [UsersModule], controllers: [DevController] })
export class DevModule {}
