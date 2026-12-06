import Anthropic from '@anthropic-ai/sdk';
import { Logger, Module } from '@nestjs/common';
import {
  AppConfig,
  AI_EXTRACT_MODEL,
  AI_INSIGHT_MODEL,
  ILMU_EXTRACT_MODEL,
  ILMU_INSIGHT_MODEL,
} from '../../config/app-config';
import { FallbackCaptureExtractor, FallbackInsightWriter } from './ai-fallback';
import {
  AI_BATCH_POLL_MS,
  ANTHROPIC_CLIENT,
  CAPTURE_EXTRACTOR,
  CaptureExtractor,
  DEFAULT_BATCH_POLL_MS,
  ILMU_CLIENT,
  INSIGHT_WRITER,
  InsightWriter,
} from './ai.types';
import { AnthropicCaptureExtractor } from './anthropic-capture-extractor';
import { AnthropicInsightWriter } from './anthropic-insight-writer';
import { FakeInsightWriter } from './fake-insight-writer';
import { ilmuClient } from './ilmu-call';
import { IlmuCaptureExtractor } from './ilmu-capture-extractor';
import { IlmuInsightWriter } from './ilmu-insight-writer';

/** SDK retries for 408/409/429/5xx and connection errors (TR-AI-04). */
export const AI_MAX_RETRIES = 2;

/**
 * ILMU is the main provider when ILMU_API_KEY is set, and Claude answers what ILMU does not
 * when ANTHROPIC_API_KEY is set too (ADR 0026). With one key, that provider works alone. With
 * neither, the insight writer is a deterministic fake and there is no capture extractor.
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
    {
      provide: ILMU_CLIENT,
      inject: [AppConfig],
      useFactory: (config: AppConfig): Anthropic | null =>
        config.ai.ilmuApiKey ? ilmuClient(config.ai.ilmuApiKey, AI_MAX_RETRIES) : null,
    },
    { provide: AI_BATCH_POLL_MS, useValue: DEFAULT_BATCH_POLL_MS },
    {
      provide: CAPTURE_EXTRACTOR,
      inject: [ANTHROPIC_CLIENT, ILMU_CLIENT],
      useFactory: (claude: Anthropic | null, ilmu: Anthropic | null): CaptureExtractor | null => {
        const logger = new Logger(AiModule.name);
        const main = ilmu ? new IlmuCaptureExtractor(ilmu, ILMU_EXTRACT_MODEL) : null;
        const second = claude ? new AnthropicCaptureExtractor(claude, AI_EXTRACT_MODEL) : null;
        if (main && second) {
          logger.log(
            `Capture extractor: ILMU ${ILMU_EXTRACT_MODEL}, fallback Anthropic ${AI_EXTRACT_MODEL}`,
          );
          return new FallbackCaptureExtractor(main, second, ILMU_EXTRACT_MODEL);
        }
        if (main) {
          logger.warn(`Capture extractor: ILMU ${ILMU_EXTRACT_MODEL}, no fallback`);
          return main;
        }
        if (second) {
          logger.log(`Capture extractor: Anthropic ${AI_EXTRACT_MODEL}`);
          return second;
        }
        // BR-AIX-04: no fake reader; the endpoint answers 503 and the phone keeps its own reading.
        logger.warn('Capture extractor: off (ILMU_API_KEY and ANTHROPIC_API_KEY are not set)');
        return null;
      },
    },
    {
      provide: INSIGHT_WRITER,
      inject: [ANTHROPIC_CLIENT, ILMU_CLIENT, AI_BATCH_POLL_MS],
      useFactory: (
        claude: Anthropic | null,
        ilmu: Anthropic | null,
        pollMs: number,
      ): InsightWriter => {
        const main = ilmu ? new IlmuInsightWriter(ilmu, ILMU_INSIGHT_MODEL) : null;
        const second = claude ? new AnthropicInsightWriter(claude, AI_INSIGHT_MODEL, pollMs) : null;
        if (main && second) return new FallbackInsightWriter(main, second);
        return main ?? second ?? new FakeInsightWriter();
      },
    },
  ],
  exports: [CAPTURE_EXTRACTOR, INSIGHT_WRITER],
})
export class AiModule {}
