/**
 * The seed copies a few pure rules from the API and the simulator (it is its own npm package).
 * These tests import the originals and check the copies give the same answers on the seed.
 */
import { describe, expect, it } from 'vitest';
import * as apiCategories from '../../services/api/src/modules/categories/categories.rules.js';
import * as apiCrowd from '../../services/api/src/modules/suggestions/crowd.rules.js';
import { TEMPLATES as SIM_TEMPLATES } from '../../services/sim-worker/src/templates.js';
import { generate } from '../src/generate/index.js';
import { DEFAULT_CATEGORIES } from '../src/rules/categories.js';
import { chooseVote, computeVoterHash, evaluateCrowd } from '../src/rules/crowd.js';
import { TEMPLATES } from '../src/rules/templates.js';

const { snapshot } = generate();

describe('parity with services/api', () => {
  it('the 17 default categories have the API ids, names, buckets and colours', () => {
    expect(
      DEFAULT_CATEGORIES.map((c) => ({ ...c })),
    ).toEqual(apiCategories.DEFAULT_CATEGORIES.map((c) => ({ ...c })));
  });

  it('BR-CRD-03 voter hash is the same HMAC-SHA256', () => {
    for (const u of snapshot.tables.users) {
      expect(computeVoterHash('local-dev-crowd-hash-secret-not-for-prod', u.id)).toBe(
        apiCrowd.computeVoterHash('local-dev-crowd-hash-secret-not-for-prod', u.id),
      );
    }
  });

  it('BR-CRD-02 evaluation matches for every seeded directory key', () => {
    const keys = new Set(snapshot.tables.crowd_directory.map((d) => `${d.type}|${d.counterparty_key}`));
    for (const k of keys) {
      const [type, key] = k.split('|') as ['spent' | 'received', string];
      const counts = snapshot.tables.crowd_directory
        .filter((d) => d.type === type && d.counterparty_key === key)
        .map((d) => ({ canonicalId: d.canonical_id, votes: d.votes }));
      const ours = evaluateCrowd(counts);
      const theirs = apiCrowd.evaluateCrowd(counts);
      expect(ours.pickedCanonicalId).toBe(theirs.pickedCanonicalId);
      expect(ours.voters).toBe(theirs.voters);
      expect(ours.chips.map((c) => c.canonicalId)).toEqual(theirs.chips.map((c) => c.canonicalId));
    }
  });

  it('BR-CRD-01 vote choice matches, ties included', () => {
    const cases = [
      [{ canonicalId: 'food', count: 3, lastPaidAt: 10 }, { canonicalId: 'groceries', count: 3, lastPaidAt: 20 }],
      [{ canonicalId: 'food', count: 3, lastPaidAt: 20 }, { canonicalId: 'groceries', count: 3, lastPaidAt: 20 }],
      [{ canonicalId: 'salary', count: 9, lastPaidAt: 20 }, { canonicalId: 'food', count: 1, lastPaidAt: 1 }],
      [{ canonicalId: 'not-a-default', count: 9, lastPaidAt: 20 }],
    ];
    for (const c of cases) {
      expect(chooseVote(c, 'spent')).toBe(
        apiCrowd.chooseVote(c.map((x) => ({ ...x, lastPaidAt: new Date(x.lastPaidAt) })), 'spent'),
      );
    }
  });
});

describe('parity with services/sim-worker (Appendix C)', () => {
  it('every seed template has the simulator text', () => {
    for (const t of Object.values(TEMPLATES)) {
      const sim = SIM_TEMPLATES.find((s) => s.id === t.id);
      expect(sim, t.id).toBeDefined();
      expect(t.text).toBe(sim?.text);
      expect(t.app).toBe(sim?.app);
    }
  });
});
