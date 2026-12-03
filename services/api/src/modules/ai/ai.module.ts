import Anthropic from '@anthropic-ai/sdk';
import { Logger, Module } from '@nestjs/common';
import { AppConfig } from '../../config/app-config';
import {
  AI_BATCH_POLL_MS,
  ANTHROPIC_CLIENT,
  CATEGORY_GUESSER,
  CategoryGuesser,
  DEFAULT_BATCH_POLL_MS,
  INSIGHT_WRITER,
  InsightWriter,
} from './ai.types';
import { AnthropicCategoryGuesser } from './anthropic-category-guesser';
import { AnthropicInsightWriter } from './anthropic-insight-writer';
import { FakeCategoryGuesser } from './fake-category-guesser';
import { FakeInsightWriter } from './fake-insight-writer';

/** SDK retries for 408/409/429/5xx and connection errors (TR-AI-04). */
export const AI_MAX_RETRIES = 2;

/** Anthropic when ANTHROPIC_API_KEY is set, else the deterministic fakes. One shared SDK client. */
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
      provide: CATEGORY_GUESSER,
      inject: [AppConfig, ANTHROPIC_CLIENT],
      useFactory: (config: AppConfig, client: Anthropic | null): CategoryGuesser => {
        const logger = new Logger(AiModule.name);
        if (client) {
          logger.log(`Category guesser: Anthropic ${config.ai.guessModel}`);
          return new AnthropicCategoryGuesser(client, config.ai.guessModel);
        }
        logger.warn('Category guesser: fake word table (ANTHROPIC_API_KEY is not set)');
        return new FakeCategoryGuesser();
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
  exports: [CATEGORY_GUESSER, INSIGHT_WRITER],
})
export class AiModule {}
