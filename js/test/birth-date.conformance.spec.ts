import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { BirthDate } from '../src/birth-date/index';
import { FormatError } from '../src/common/errors';

type Vec = {
  input: string;
  options?: { today?: string };
  isValid?: boolean;
  code?: string;
  normalized?: string;
  format?: string;
};
const vectors: Vec[] = JSON.parse(
  readFileSync(fileURLToPath(new URL('../../test/vectors/birth_date.json', import.meta.url)), 'utf8'),
);

describe('birth date conformance', () => {
  for (const v of vectors) {
    it(`birth_date: "${v.input}" ${JSON.stringify(v.options ?? {})}`, () => {
      const o = v.options ?? {};
      const r = BirthDate.validate(v.input, o);
      if (v.isValid !== undefined) expect(r.ok).toBe(v.isValid);
      if (v.code !== undefined) expect(r.ok ? undefined : r.issues[0].code).toBe(v.code);
      if (v.normalized !== undefined && r.ok) expect(r.normalized).toBe(v.normalized);
      if (v.format !== undefined) expect(BirthDate.format(v.input, o)).toBe(v.format);
      expect(BirthDate.isValid(v.input, o)).toBe(r.ok);
      expect(BirthDate.tryFormat(v.input, o)).toBe(r.ok ? BirthDate.format(v.input, o) : null);
    });
  }

  it('normalize and format throw FormatError on a bad value', () => {
    expect(() => BirthDate.normalize('31.04.1980')).toThrow(FormatError);
    expect(() => BirthDate.format('31.04.1980')).toThrow(FormatError);
  });

  it('without today, a date tomorrow on this device is in the future', () => {
    const d = new Date();
    d.setDate(d.getDate() + 1);
    const morgen = `${String(d.getDate()).padStart(2, '0')}.${String(d.getMonth() + 1).padStart(2, '0')}.${d.getFullYear()}`;
    const r = BirthDate.validate(morgen);
    expect(r.ok ? undefined : r.issues[0].code).toBe('birthDateInFuture');
  });
});
