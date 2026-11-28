import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { SmallBusinessId } from '../src/small-business-id/index';
import { FormatError } from '../src/common/errors';

type Vec = { input: string; isValid?: boolean; code?: string; normalized?: string; country?: string };
const vectors: Vec[] = JSON.parse(
  readFileSync(fileURLToPath(new URL('../../test/vectors/small_business_id.json', import.meta.url)), 'utf8'),
);

describe('small business id conformance', () => {
  for (const v of vectors) {
    it(`small_business_id: "${v.input}"`, () => {
      const r = SmallBusinessId.validate(v.input);
      if (v.isValid !== undefined) expect(r.ok).toBe(v.isValid);
      if (v.code !== undefined) expect(r.ok ? undefined : r.issues[0].code).toBe(v.code);
      if (v.normalized !== undefined && r.ok) expect(r.normalized).toBe(v.normalized);
      if (v.country !== undefined) expect(SmallBusinessId.country(v.input)).toBe(v.country);
      expect(SmallBusinessId.isValid(v.input)).toBe(r.ok);
    });
  }

  it('normalize throws FormatError on a bad value, country is null', () => {
    expect(() => SmallBusinessId.normalize('AT123456789-EX')).toThrow(FormatError);
    expect(SmallBusinessId.country('AT123456789-EX')).toBeNull();
  });
});
