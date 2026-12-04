# Changelog

## 0.17.1

**Birth date: typing digit by digit.** `BirthDate.formatPartial` now works
part by part (day, month, year): a full day or month gets its dot before the
next digit also after dots typed earlier. 0.17.0 inserted dots only into
digits-only input, so typing `24121980` one key at a time ended as
`24.121980` once the first dot was there. Still never pads or reorders.

## 0.17.0

**Birth date.** New `BirthDate`: a date of birth typed as `DD.MM.YYYY` (day
and month may have one digit) or given as ISO `YYYY-MM-DD`. Valid when it is a
real calendar date (29 February only in leap years), not after `today` and at
most 130 years before it. Option `today` (`YYYY-MM-DD`) is the caller's current
day, e.g. the day in Vienna on a server; without it the device's local date
applies, no time-zone data is read. `normalize` returns `YYYY-MM-DD`, `format`
`DD.MM.YYYY`; `isValid`, `validate`, `tryFormat`, `formatPartial` (inserts the
dots in digits-only input, never pads or reorders) and `fieldDescriptor`
(digits keyboard, 10 characters). New issue codes `birthDateEmpty`,
`birthDateBadFormat`, `birthDateNotADate`, `birthDateInFuture`,
`birthDateTooOld`. Dart and JS identical, vectors in
`test/vectors/birth_date.json`, `format_partial.json` and
`field_descriptor.json`.

## 0.16.0

**Tax number Germany.** `TaxNumber` now takes `country: 'DE'`: the 13-digit
ELSTER format and the printed state formats (`FFF/BBB/UUUUP`, `FF/BBB/UUUUP`,
Hessen `0FF/BBB/UUUUP`, NRW `FFF/BBBB/UUUP`). New option `state` (ISO 3166-2:DE
code without `DE-`, e.g. `BY`): required for the state formats, optional for
the 13-digit form where it is checked against the number. `normalize` returns
the 13-digit ELSTER form, `format` the state format, `parse` adds `state`.
The check digit follows the method of each state (11er, 2er, modified 11er,
Berlin A/B), formal rules (fifth digit 0, district, NRW serial) included; the
source is named in `tax_number_de`. Whether the Finanzamt number exists is not
checked. Rheinland-Pfalz numbers whose digit sum is divisible by 10 are
invalid (the source yields a two-digit check digit, chapter 6.1). Berlin
offices missing from the source's method table accept method A or B.
New issue code `taxNumberBadFormat`.

**Small-business ID.** New `SmallBusinessId`: the EU small-business
identification number `AT-<middle>-EX` (two-letter prefix, 1 to 20 characters
A-Z/0-9, suffix `-EX`, upper-case only). `isValid`, `validate`, `normalize`,
`country`. New issue codes `smallBusinessIdEmpty`, `smallBusinessIdBadFormat`.
Dart and JS identical, vectors in `test/vectors/tax_number.json` and
`test/vectors/small_business_id.json`.

## 0.15.0

**Gender.** New `Gender`: the five values of the Austrian civil register
(Personenstand) as one-letter codes – `m` male, `f` female, `d` diverse,
`i` inter, `o` open. "No entry" is deliberately not a value: forms that require
a gender (payroll: the L16 wage slip) have no way to report it. `validate`
also accepts the German and English words and `w` (weiblich),
case-insensitive. `isValid`, `normalize`, `label` (German by default, `en`)
and `options` for a select. New issue codes `genderEmpty`, `genderUnknown`.
Dart and JS identical, vectors in `test/vectors/gender.json`.

## 0.14.1

**Docs and examples.** The Austrian example VAT ID (`VatId` field metadata,
README, tests) is now the made-up `ATU12345675`. No behaviour change.

## 0.14.0

**Voucher codes.** New `VoucherCode`: 12-symbol codes over Crockford Base32
(`0-9A-Z` without I, L, O, U) whose last symbol is a **Damm check symbol over
GF(32)** (x^5 + x^2 + 1). It catches every single-symbol error and every swap
of two adjacent symbols. Input is case-insensitive, `O` reads as `0`, `I`/`L`
read as `1`, spaces and dashes are ignored. `validate`, `isValid`, `normalize`,
`format` (`XXXX-XXXX-XXXX`), `tryFormat`, `fieldDescriptor`, `formatPartial`,
plus `generate` (from at least 11 random bytes, supplied by the caller) and
`checkSymbol`. New issue codes `voucherCodeEmpty`, `voucherCodeBadChars`,
`voucherCodeBadLength`, `voucherCodeBadChecksum`. Dart and JS identical,
vectors in `test/vectors/voucher_code.json`.

## 0.13.0

**Company register — the Austrian courts.** `CompanyRegister.courts` lists the
sixteen Firmenbuchgerichte (Handelsgericht Wien, Landesgericht für
Zivilrechtssachen Graz and the fourteen Landesgerichte incl. Krems an der
Donau, Steyr, Wels and Ried im Innkreis; § 120 JN, justiz.gv.at, checked
2026-08) with `code`, `name`, `city`, `bundesland` (ISO 3166-2:AT) and
`bundeslandName`. `CompanyRegister.court(input)` resolves free text — „LG
Salzburg", „Landesgericht Salzburg", „Salzburg", `LG_SALZBURG` — to one entry
and returns `null` for anything else (a federal state, a foreign court). Dart
and JS identical, vectors in `test/vectors/company_register_courts.json`.
See the root CHANGELOG for the strict URL options of this release.

## 0.12.0

**Breaking — social-security numbers with a serial below 100 are now rejected.**
The Austrian Laufnummer is only ever issued in the range 100-999, so its first
digit is never zero. Validation checked the mod-11 check digit alone, which let
through 90.909.091 numbers that cannot have been issued, `0000000000` among
them — a tenth of everything it accepted. `0000TTMMJJ` in particular is the
form written on Austrian paperwork to mean "insurance number unknown, birth
date follows", so this was the likeliest wrong answer in practice, not a
theoretical one. The new `ssnBadSerial` code is reported before the checksum,
so a number wrong on both counts reports the serial it cannot have rather than
a check-digit failure that would send you looking in the wrong place.

**`SocialSecurityInfo.birthDate` is documented for what it is.** No behaviour
changed. The field was described as null whenever the digits do not form a real
calendar date, which is accurate but reads as a promise that a non-null value is
the person's date of birth. It is not: someone whose birthday is unknown is
registered as 1 January or 1 July of their birth year, and that is an ordinary
calendar date no inspection can tell from a real one. § 358 ASVG is explicit
that the date carried in the number has no civil-status quality. Collect a date
of birth separately if you need one.


## 0.11.2

**Fix — Irish VAT IDs could not be typed.** The historical Irish form carries a
`+` or `*` in second position, which `validate` accepts but the field
descriptor's `allowedChars` did not list — so `formatPartial` deleted the
character again on every keystroke and the number was impossible to enter into
a field built from the descriptor.

**Swiss numbers with their usual suffix are accepted.**
`CHE-116.281.710 MWST` is how a Swiss UID is normally written (the marker says
the holder is VAT-registered) and is exactly what gets copied out of an
imprint; the suffix is now dropped instead of rejected. `HR/MWST`, `TVA` and
`IVA` likewise.

**Three more countries, each with its real check digit:** Norway (`NO`,
Organisasjonsnummer + `MVA`), Serbia (`RS`, ISO 7064 MOD 11,10) and Türkiye
(`TR`, Vergi Kimlik Numarası). 33 prefixes in total.

**UK government and health-authority numbers in their long form**
(`GD8888nnn` plus two check digits) are recognised; previously only the short
`GD001`/`HA599` spelling was.

Still rejected, and deliberately so for now: Liechtenstein, Iceland and the
EU one-stop-shop numbers (`EU…`/`IM…`). None of them carries a check digit, so
accepting them would mean introducing a structure-only tier — a design
decision rather than a patch, since this package promises that a valid result
means the arithmetic was verified.


## 0.11.1

- `VatId.prefixFor(country)` — the VAT prefix a country writes in front of its
  number (`ATU`, `CHE`, `EL`, `XI` and otherwise the ISO code), or null when the
  country has no VAT ID here. A form that shows the prefix beside the input, or
  re-prefixes a number when the user switches country, could not get at this;
  deriving it from the ISO code is wrong for four countries.


## 0.11.0

Six new types and, for the TypeScript port, a `dom` subpath.

- **`VatId`** — VAT identification numbers for the 27 EU member states plus
  Switzerland, the United Kingdom and Northern Ireland. Every one of them is
  verified with its real check-digit algorithm; there is no structure-only
  tier, and the dispatch throws rather than silently degrading. `parse` reports
  the ISO country, the tax-side prefix (`EL` for Greece, `XI` for Northern
  Ireland) and a `subtype` for the countries that pack several identifiers into
  one field. `viesRequest` / `parseViesResponse` are an offline seam around the
  EU's VIES service — the package still makes no network call.
- **`Bic`** — ISO 9362, with the country segment checked against the bundled
  country table and the location code's second character parsed into
  `BicInfo.kind`, so a test-and-training BIC cannot slip into a payment file
  unnoticed. `Bic.matchesIban` cross-checks a BIC against an IBAN.
- **`Gtin`** — GS1 mod-10 for EAN-8, UPC-A, EAN-13 and ITF-14, plus the
  zero-padded `gtin14` form and `Gtin.checkDigit` for completing a scan.
- **`SocialSecurityNumber`** — Austria. The checksum alone decides validity:
  months 13-15 and placeholder birthdays are genuinely issued, so `birthDate`
  is simply null for them. The century is never inferred.
- **`CompanyRegister`** — Austria. The Firmenbuchnummer check letter, verified
  against twelve published numbers. The widely repeated `mod 26` rule turns out
  to be wrong; see `doc/algorithms.md`.
- **`TaxNumber`** — Austria. The Abgabenkontonummer's Luhn check digit and
  `12-345/6789` formatting. The Finanzamt number is reported but never used to
  reject.
- Every new type ships `fieldDescriptor` and `formatPartial` like the rest.

**Breaking-ish:** `IssueCode` gained 27 members. Adding enum values is
source-breaking for an exhaustive Dart `switch` over it — add a default branch
if you have one.

The TypeScript port additionally gains:

- **`@kreiseck/validator/dom`** — `fieldAttrs(descriptor)` maps a
  `FieldDescriptor` onto HTML input attributes (the mapping that until now
  existed only as a table in the README), `filterValue` applies its character
  filter, and `bindInput(el, …)` binds a live element: attributes, as-you-type
  formatting with caret preservation, and an `empty` / `valid` / `invalid`
  callback on blur. It is a separate subpath and is not re-exported from the
  main entry, which stays platform-neutral.


## 0.10.0

- Added `FieldDescriptor` (`keyboard`, `autofill`, `capitalization`,
  `maxLength`, `example`, `allowedChars`) and a `fieldDescriptor(...)` method
  on every type, taking the same options as `validate`.
- Added `formatPartial(...)` on every type: as-you-type formatting that never
  throws and, for the nine grouping types, agrees with `format` on valid input.
- `PostalPattern` gained `example`, `charset` and `length`; the postal metadata
  table was regenerated. `length` (the canonical formatted length, separators
  included) is mechanically derived from each country's pattern, so
  `PostalCode.fieldDescriptor({ country }).maxLength` and `formatPartial`'s
  truncation are now set for all 51 countries instead of only the 23 with a
  curated `example`.
- `Phone.fieldDescriptor(...).example` is now always `null`: the previous
  synthetic construction (`+{callingCode}1234567`) produced a plausible-
  looking but fabricated example for most countries and `null` for the rest,
  contradicting the never-invented-example principle applied to postal codes.
- `Host.formatPartial` no longer drops non-ASCII characters (e.g.
  `münchen.de` previously became the different, plausible-looking
  `mnchen.de`); it now leaves them in place since the module is ASCII-only
  and would reject the value either way.
- `Phone.formatPartial`'s options type no longer structurally accepts an
  `international` property (it was silently ignored — the value is always
  derived from a leading `+`).
