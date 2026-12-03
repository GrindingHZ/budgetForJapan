import Anthropic from '@anthropic-ai/sdk';
import { Logger, Module } from '@nestjs/common';
import { AppConfig } from '../../config/app-config';
import {
  AI_BATCH_POLL_MS,
  ANTHROPIC_CLIENT,
  CAPTURE_EXTRACTOR,
  CaptureExtractor,
  DEFAULT_BATCH_POLL_MS,
  INSIGHT_WRITER,
  InsightWriter,
} from './ai.types';
import { AnthropicCaptureExtractor } from './anthropic-capture-extractor';
import { AnthropicInsightWriter } from './anthropic-insight-writer';
import { FakeInsightWriter } from './fake-insight-writer';

/** SDK retries for 408/409/429/5xx and connection errors (TR-AI-04). */
export const AI_MAX_RETRIES = 2;

/**
 * Anthropic when ANTHROPIC_API_KEY is set; without it the insight writer is a deterministic
 * fake and there is no capture extractor. One shared SDK client.
 */
@Module({
  providers: [
    {
      provide: ANTHROPIC_CLIENT,
      inject: [AppConfig],
      useFactory: (config: AppConfig): Anthropic | null =>
        config.ai.apiKey
          ? new Anthropic({ apiKey: config.ai.apiKey, maxRetries: AI_MAX_RETRIES })
          : null,
    },
    { provide: AI_BATCH_POLL_MS, useValue: DEFAULT_BATCH_POLL_MS },
    {
      provide: CAPTURE_EXTRACTOR,
      inject: [AppConfig, ANTHROPIC_CLIENT],
      useFactory: (config: AppConfig, client: Anthropic | null): CaptureExtractor | null => {
        const logger = new Logger(AiModule.name);
        if (client) {
          logger.log(`Capture extractor: Anthropic ${config.ai.extractModel}`);
          return new AnthropicCaptureExtractor(client, config.ai.extractModel);
        }
        // BR-AIX-04: no fake reader; the endpoint answers 503 and the phone keeps its own reading.
        logger.warn('Capture extractor: off (ANTHROPIC_API_KEY is not set)');
        return null;
      },
    },
    {
      provide: INSIGHT_WRITER,
      inject: [AppConfig, ANTHROPIC_CLIENT, AI_BATCH_POLL_MS],
      useFactory: (config: AppConfig, client: Anthropic | null, pollMs: number): InsightWriter =>
        client
          ? new AnthropicInsightWriter(client, config.ai.insightModel, pollMs)
          : new FakeInsightWriter(),
    },
  ],
  exports: [CAPTURE_EXTRACTOR, INSIGHT_WRITER],
})
export class AiModule {}
