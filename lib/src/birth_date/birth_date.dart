import '../common/field_descriptor.dart';
import '../common/issue_code.dart';
import '../common/validation_result.dart';

/// A person's date of birth, typed as `DD.MM.YYYY` (day and month may have one
/// digit) or given as ISO `YYYY-MM-DD`. Valid when it is a real calendar date,
/// not after `today` and at most 130 years before it. `today` (`YYYY-MM-DD`)
/// is the caller's notion of the current day, e.g. the day in Vienna on a
/// server; without it the device's local date applies. No time-zone data is
/// read. The normalized value is `YYYY-MM-DD`, [format] gives `DD.MM.YYYY`.
class BirthDate {
  BirthDate._();

  static const int _maxYears = 130;
  static final RegExp _dotted = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$');
  static final RegExp _iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static bool _isLeap(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

  static const List<int> _monthDays = [
    31,
    0,
    31,
    30,
    31,
    30,
    31,
    31,
    30,
    31,
    30,
    31
  ];

  static int _daysIn(int y, int m) =>
      m == 2 ? (_isLeap(y) ? 29 : 28) : _monthDays[m - 1];

  static String _pad(int n, int w) => n.toString().padLeft(w, '0');

  static String _isoOf(int y, int m, int d) =>
      '${_pad(y, 4)}-${_pad(m, 2)}-${_pad(d, 2)}';

  static (int, int, int) _todayOf(String? today) {
    if (today != null) {
      final t = _iso.firstMatch(today);
      if (t == null) {
        throw ArgumentError.value(today, 'today', 'must be YYYY-MM-DD');
      }
      return (int.parse(t[1]!), int.parse(t[2]!), int.parse(t[3]!));
    }
    final n = DateTime.now();
    return (n.year, n.month, n.day);
  }

  /// Validates [input], returning a [Valid] with `YYYY-MM-DD`.
  static ValidationResult validate(String input, {String? today}) {
    final s = input.trim();
    if (s.isEmpty) {
      return const Invalid([
        ValidationIssue(IssueCode.birthDateEmpty, 'Date of birth is empty.')
      ]);
    }
    final dot = _dotted.firstMatch(s);
    final iso = dot == null ? _iso.firstMatch(s) : null;
    if (dot == null && iso == null) {
      return const Invalid([
        ValidationIssue(IssueCode.birthDateBadFormat,
            'Date of birth must look like 24.12.1980.')
      ]);
    }
    final y = int.parse(dot != null ? dot[3]! : iso![1]!);
    final m = int.parse(dot != null ? dot[2]! : iso![2]!);
    final d = int.parse(dot != null ? dot[1]! : iso![3]!);
    if (y < 1 || m < 1 || m > 12 || d < 1 || d > _daysIn(y, m)) {
      return const Invalid([
        ValidationIssue(
            IssueCode.birthDateNotADate, 'This date does not exist.')
      ]);
    }
    final (ty, tm, td) = _todayOf(today);
    final value = _isoOf(y, m, d);
    if (_isoOf(ty, tm, td).compareTo(value) < 0) {
      return const Invalid([
        ValidationIssue(
            IssueCode.birthDateInFuture, 'Date of birth is in the future.')
      ]);
    }
    // Earliest accepted day: today minus 130 years, same month and day;
    // 29 February falls back to 28 February when that year has none.
    final ey = ty - _maxYears;
    final ed = td > _daysIn(ey, tm) ? _daysIn(ey, tm) : td;
    if (value.compareTo(_isoOf(ey, tm, ed)) < 0) {
      return const Invalid([
        ValidationIssue(IssueCode.birthDateTooOld,
            'Date of birth is more than 130 years ago.')
      ]);
    }
    return Valid(value);
  }

  /// True when [validate] returns a [Valid].
  static bool isValid(String input, {String? today}) =>
      validate(input, today: today) is Valid;

  /// Returns `YYYY-MM-DD`. Throws [FormatException] if invalid.
  static String normalize(String input, {String? today}) =>
      switch (validate(input, today: today)) {
        Valid(:final normalized) => normalized,
        Invalid(:final issues) => throw FormatException(issues.first.message),
      };

  /// Returns `DD.MM.YYYY`. Throws [FormatException] if invalid.
  static String format(String input, {String? today}) {
    final p = normalize(input, today: today).split('-');
    return '${p[2]}.${p[1]}.${p[0]}';
  }

  /// `DD.MM.YYYY`, or null when [input] is not valid.
  static String? tryFormat(String input, {String? today}) =>
      validate(input, today: today) is Valid
          ? format(input, today: today)
          : null;

  /// Input characteristics of a date-of-birth field.
  static FieldDescriptor fieldDescriptor() => const FieldDescriptor(
        keyboard: KeyboardType.digits,
        maxLength: 10,
        example: '24.12.1980',
        allowedChars: '0-9.',
      );

  /// Formats while typing, part by part (day up to 2 digits, month up to 2,
  /// year up to 4). Keeps digits and dots only. A full day or month gets its
  /// dot before the next digit, also after dots typed earlier; a typed dot ends
  /// a non-empty day or month, an empty part ignores it, and a dot or a fifth
  /// digit in the year ends the date. Never pads or reorders, so every digit of
  /// the output is a digit of the input in the same order. Idempotent. Never
  /// throws.
  static String formatPartial(String input) {
    const max = [2, 2, 4];
    final out = StringBuffer();
    var part = 0;
    var len = 0;
    for (final c in input.replaceAll(RegExp(r'[^0-9.]'), '').split('')) {
      if (c == '.') {
        if (len == 0) continue;
        if (part == 2) break;
        out.write('.');
        part++;
        len = 0;
        continue;
      }
      if (len == max[part]) {
        if (part == 2) break;
        out.write('.');
        part++;
        len = 0;
      }
      out.write(c);
      len++;
    }
    return out.toString();
  }
}
