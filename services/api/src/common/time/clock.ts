import { Global, Injectable, Module } from '@nestjs/common';

/** Injectable time source so services and tests agree on "now". */
@Injectable()
export class Clock {
  now(): Date {
    return new Date();
  }
}

@Global()
@Module({ providers: [Clock], exports: [Clock] })
export class ClockModule {}
