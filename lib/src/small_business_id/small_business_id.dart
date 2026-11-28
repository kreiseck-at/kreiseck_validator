import '../common/issue_code.dart';
import '../common/validation_result.dart';

/// Identification number of a small business (Kleinunternehmer) in the
/// EU-wide small-business scheme: two-letter country prefix, a middle part and
/// the suffix `-EX`, e.g. `AT-123456789-EX`. The Austrian USP describes it as
/// "KU-Identifikationsnummer mit dem Präfix AT- und dem Suffix -EX"; the
/// middle part is not specified anywhere, so only its alphabet (A-Z, 0-9) and
/// length (1 to 20) are checked — no check digit. Case matters: lower-case is
/// rejected, surrounding blanks are ignored.
class SmallBusinessId {
  SmallBusinessId._();

  static final RegExp _re = RegExp(r'^([A-Z]{2})-[A-Z0-9]{1,20}-EX$');

  /// Validates [input], returning a [Valid] with the trimmed number.
  static ValidationResult validate(String input) {
    final s = input.trim();
    if (s.isEmpty) {
      return const Invalid([
        ValidationIssue(
            IssueCode.smallBusinessIdEmpty, 'Small-business ID is empty.')
      ]);
    }
    if (!_re.hasMatch(s)) {
      return const Invalid([
        ValidationIssue(IssueCode.smallBusinessIdBadFormat,
            'Small-business ID must look like AT-123456789-EX.')
      ]);
    }
    return Valid(s);
  }

  /// True when [validate] returns a [Valid].
  static bool isValid(String input) => validate(input) is Valid;

  /// Returns the trimmed number. Throws [FormatException] if invalid.
  static String normalize(String input) => switch (validate(input)) {
        Valid(:final normalized) => normalized,
        Invalid(:final issues) => throw FormatException(issues.first.message),
      };

  /// The two-letter country prefix, or null when [input] is not valid.
  static String? country(String input) => switch (validate(input)) {
        Valid(:final normalized) => normalized.substring(0, 2),
        Invalid() => null,
      };
}
