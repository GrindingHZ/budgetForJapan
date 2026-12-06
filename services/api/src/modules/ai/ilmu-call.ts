import Anthropic from '@anthropic-ai/sdk';

/** ILMU's Anthropic-compatible endpoint (YTL AI Labs, hosted in Malaysia). The SDK adds /v1/messages. */
export const ILMU_BASE_URL = 'https://api.ilmu.ai/anthropic';

/**
 * ILMU stores request and response text for 30 days unless a request opts out. The app tells
 * people the notification text is not stored, so every request carries this header.
 */
export const ILMU_NO_CAPTURE_HEADER = { 'X-ILMU-No-Capture': 'true' } as const;

export function ilmuClient(apiKey: string, maxRetries: number): Anthropic {
  return new Anthropic({
    apiKey,
    baseURL: ILMU_BASE_URL,
    maxRetries,
    defaultHeaders: ILMU_NO_CAPTURE_HEADER,
  });
}

/**
 * The JSON value in a model reply. ILMU ignores `output_config.format`, so the shape is asked
 * for in the prompt and the reply may arrive in a markdown fence or with words around it.
 * undefined = no JSON object found.
 */
export function jsonFromReply(text: string): unknown {
  const start = text.indexOf('{');
  const end = text.lastIndexOf('}');
  if (start < 0 || end <= start) return undefined;
  try {
    return JSON.parse(text.slice(start, end + 1));
  } catch {
    return undefined;
  }
}

/** The reply's text blocks joined; thinking blocks are left out. */
export function replyText(message: Anthropic.Messages.Message): string {
  return message.content
    .filter((b): b is Anthropic.Messages.TextBlock => b.type === 'text')
    .map((b) => b.text)
    .join('');
}
