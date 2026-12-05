import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import {
  amountIndexOf,
  counterpartyOccurs,
  matchTemplate,
  skeletonOf,
  templateId,
} from '../skeleton';

interface Vector {
  name: string;
  app: string;
  title: string | null;
  text: string;
  counterparty: string | null;
  amountSen: number | null;
  expect: {
    counterpartyOccurs: boolean;
    title: string;
    body: string;
    id: string;
    amountIndex: number | null;
  };
  reads: {
    title: string | null;
    text: string;
    expect: { counterparty: string | null; amountSen: number | null } | null;
  }[];
}

const { cases } = JSON.parse(
  readFileSync(
    join(__dirname, '../../../../../../packages/api-contract/fixtures/skeleton-vectors.json'),
    'utf8',
  ),
) as { cases: Vector[] };

describe('notification skeletons (shared vectors)', () => {
  it.each(cases.map((c) => [c.name, c] as const))('%s', (_, c) => {
    const occurs = c.counterparty ? counterpartyOccurs(c.title, c.text, c.counterparty) : false;
    expect(occurs).toBe(c.expect.counterpartyOccurs);
    const cp = occurs ? c.counterparty : null;
    const title = skeletonOf(c.title, cp);
    const body = skeletonOf(c.text, cp);
    expect({ title, body }).toEqual({ title: c.expect.title, body: c.expect.body });
    expect(templateId(c.app, title, body)).toBe(c.expect.id);
    const amountIndex = c.amountSen === null ? null : amountIndexOf(c.title, c.text, c.amountSen);
    expect(amountIndex).toBe(c.expect.amountIndex);
    for (const r of c.reads) {
      expect(matchTemplate({ title, body, amountIndex }, r.title, r.text)).toEqual(r.expect);
    }
  });
});
