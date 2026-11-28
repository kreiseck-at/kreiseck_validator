import { valid, invalid } from '../common/types';
import type { ValidationResult } from '../common/types';
import { FormatError } from '../common/errors';

// Identification number of a small business (Kleinunternehmer) in the
// EU-wide small-business scheme: two-letter country prefix, a middle part and
// the suffix "-EX", e.g. AT-123456789-EX. The Austrian USP describes it as
// "KU-Identifikationsnummer mit dem Präfix AT- und dem Suffix -EX"; the middle
// part is not specified anywhere, so only its alphabet (A-Z, 0-9) and length
// (1 to 20) are checked -- no check digit. Case matters: lower-case is
// rejected, surrounding blanks are ignored.

const RE = /^([A-Z]{2})-[A-Z0-9]{1,20}-EX$/;

// Validates input, returning a valid result with the trimmed number.
function validate(input: string): ValidationResult {
  const s = input.trim();
  if (s.length === 0) {
    return invalid('smallBusinessIdEmpty', 'Small-business ID is empty.');
  }
  if (!RE.test(s)) {
    return invalid('smallBusinessIdBadFormat', 'Small-business ID must look like AT-123456789-EX.');
  }
  return valid(s);
}

// True when validate returns a valid result.
function isValid(input: string): boolean {
  return validate(input).ok;
}

// Returns the trimmed number. Throws FormatError if invalid.
function normalize(input: string): string {
  const r = validate(input);
  if (!r.ok) throw new FormatError(r.issues[0].message);
  return r.normalized;
}

// The two-letter country prefix, or null when the input is not valid.
function country(input: string): string | null {
  const r = validate(input);
  return r.ok ? r.normalized.substring(0, 2) : null;
}

export const SmallBusinessId = { isValid, validate, normalize, country };
