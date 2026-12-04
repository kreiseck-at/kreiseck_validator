import { valid, invalid } from '../common/types';
import type { ValidationResult } from '../common/types';
import { FormatError } from '../common/errors';
import type { FieldDescriptor } from '../common/field';

// A person's date of birth, typed as DD.MM.YYYY (day and month may have one
// digit) or given as ISO YYYY-MM-DD. Valid when it is a real calendar date,
// not after `today` and at most 130 years before it. `today` (YYYY-MM-DD) is
// the caller's notion of the current day, e.g. the day in Vienna on a server;
// without it the device's local date applies. No time-zone data is read.
// The normalized value is YYYY-MM-DD, `format` gives DD.MM.YYYY.

export interface BirthDateOptions {
  // Current day as YYYY-MM-DD; defaults to the device's local date.
  today?: string;
}

const MAX_YEARS = 130;
const DOTTED = /^(\d{1,2})\.(\d{1,2})\.(\d{4})$/;
const ISO = /^(\d{4})-(\d{2})-(\d{2})$/;

type Ymd = { y: number; m: number; d: number };

const pad = (n: number, w: number) => String(n).padStart(w, '0');
const iso = ({ y, m, d }: Ymd) => `${pad(y, 4)}-${pad(m, 2)}-${pad(d, 2)}`;
const isLeap = (y: number) => (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
const daysIn = (y: number, m: number) => [31, isLeap(y) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1];

function todayOf(o: BirthDateOptions): Ymd {
  if (o.today !== undefined) {
    const t = ISO.exec(o.today);
    if (!t) throw new Error(`BirthDate: today must be YYYY-MM-DD, got "${o.today}"`);
    return { y: +t[1], m: +t[2], d: +t[3] };
  }
  const n = new Date();
  return { y: n.getFullYear(), m: n.getMonth() + 1, d: n.getDate() };
}

// The earliest accepted date: `today` minus MAX_YEARS, same month and day;
// 29 February falls back to 28 February when that year has none.
function earliest(t: Ymd): Ymd {
  const y = t.y - MAX_YEARS;
  return { y, m: t.m, d: Math.min(t.d, daysIn(y, t.m)) };
}

const before = (a: Ymd, b: Ymd) => iso(a) < iso(b);

// Validates input, returning a valid result with YYYY-MM-DD.
function validate(input: string, o: BirthDateOptions = {}): ValidationResult {
  const s = input.trim();
  if (s.length === 0) return invalid('birthDateEmpty', 'Date of birth is empty.');
  const dot = DOTTED.exec(s);
  const is = dot ? null : ISO.exec(s);
  if (!dot && !is) return invalid('birthDateBadFormat', 'Date of birth must look like 24.12.1980.');
  const v: Ymd = dot ? { y: +dot[3], m: +dot[2], d: +dot[1] } : { y: +is![1], m: +is![2], d: +is![3] };
  if (v.y < 1 || v.m < 1 || v.m > 12 || v.d < 1 || v.d > daysIn(v.y, v.m)) {
    return invalid('birthDateNotADate', 'This date does not exist.');
  }
  const t = todayOf(o);
  if (before(t, v)) return invalid('birthDateInFuture', 'Date of birth is in the future.');
  if (before(v, earliest(t))) return invalid('birthDateTooOld', `Date of birth is more than ${MAX_YEARS} years ago.`);
  return valid(iso(v));
}

// True when validate returns a valid result.
function isValid(input: string, o: BirthDateOptions = {}): boolean {
  return validate(input, o).ok;
}

// Returns YYYY-MM-DD. Throws FormatError if invalid.
function normalize(input: string, o: BirthDateOptions = {}): string {
  const r = validate(input, o);
  if (!r.ok) throw new FormatError(r.issues[0].message);
  return r.normalized;
}

// Returns DD.MM.YYYY. Throws FormatError if invalid.
function format(input: string, o: BirthDateOptions = {}): string {
  const [y, m, d] = normalize(input, o).split('-');
  return `${d}.${m}.${y}`;
}

// DD.MM.YYYY, or null when the input is not valid.
function tryFormat(input: string, o: BirthDateOptions = {}): string | null {
  return validate(input, o).ok ? format(input, o) : null;
}

// Formats while typing, part by part (day up to 2 digits, month up to 2, year
// up to 4). Keeps digits and dots only. A full day or month gets its dot
// before the next digit, also after dots typed earlier; a typed dot ends a
// non-empty day or month, an empty part ignores it, and a dot or a fifth digit
// in the year ends the date. Never pads or reorders, so every digit of the
// output is a digit of the input in the same order. Idempotent.
function formatPartial(input: string): string {
  const max = [2, 2, 4];
  let out = '';
  let part = 0;
  let len = 0;
  for (const c of input.replace(/[^0-9.]/g, '')) {
    if (c === '.') {
      if (len === 0) continue;
      if (part === 2) break;
      out += '.';
      part++;
      len = 0;
      continue;
    }
    if (len === max[part]) {
      if (part === 2) break;
      out += '.';
      part++;
      len = 0;
    }
    out += c;
    len++;
  }
  return out;
}

// Input characteristics of a date-of-birth field.
function fieldDescriptor(): FieldDescriptor {
  return {
    keyboard: 'digits',
    autofill: null,
    capitalization: 'none',
    maxLength: 10,
    example: '24.12.1980',
    allowedChars: '0-9.',
  };
}

export const BirthDate = { isValid, validate, normalize, format, tryFormat, formatPartial, fieldDescriptor };
