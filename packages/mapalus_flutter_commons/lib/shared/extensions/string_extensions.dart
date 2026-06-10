import '../values.dart';

extension StringExtension on String {
  String get capitalizeByWord {
    if (isEmpty) {
      return "";
    }
    final trimmed = trim();
    if (trimmed.isEmpty) {
      return '';
    }
    if (trimmed.contains(' ')) {
      return trimmed
          .split(' ')
          .map(
            (element) =>
                "${element[0].toUpperCase()}${element.substring(1).toLowerCase()}",
          )
          .join(" ");
    }

    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }

  String get phoneCleanUseZero {
    return contains('+62') ? replaceFirst('+62', '0') : this;
  }

  /// Normalize any Indonesian phone shape to E.164 (`+62…`).
  ///
  /// Strips non-digits (spaces, `+`), drops a leading country code `62` or a
  /// leading trunk `0`, then prepends `+62`. Accepts `0812…`, `812…`, `62812…`,
  /// `+62 812-3456-7890`, etc. ID mobile national numbers start with `8`, so a
  /// leading `62` is unambiguously the country code.
  String get phoneCleanUseCountryCode {
    var digits = replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('62')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return '+62$digits';
  }

  /// National significant digits (E.164 minus the `+62`), used for length
  /// validation. `0812 3456 7890` / `+62812…` / `812…` all yield `812…`.
  String get phoneNationalDigits {
    var digits = replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('62')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  /// Canonical validity for an Indonesian mobile number, checked on the
  /// national significant digits (E.164 minus `+62`). ID mobile numbers start
  /// with `8` and run 9–13 national digits. Any input shape works — the getter
  /// normalizes via [phoneNationalDigits] first. Single source of truth for
  /// both the submit button gate and the submit-time guard on the sign-in flow.
  bool get isValidIdMobileNational {
    final n = phoneNationalDigits;
    return n.startsWith('8') && n.length >= 9 && n.length <= 13;
  }

  num formatCurrencyToNumber() {
    if (toLowerCase() == Values.keyFree.toLowerCase()) {
      return 0;
    }
    if (this == "-") {
      return 0;
    }

    return double.parse(replaceAll("Rp. ", "").replaceAll(".", ""));
  }

  String getStringBetween(String start, String end) {
    final startIndex = indexOf(start);
    if (startIndex == -1) {
      return ''; // Or throw an exception if you prefer
    }

    final endIndex = indexOf(end, startIndex + start.length);
    if (endIndex == -1) {
      return ''; // Or throw an exception if you prefer
    }

    return substring(startIndex + start.length, endIndex);
  }

  String get toInitials {
    if (contains(" ")) {
      return split(" ").map((e) => e[0]).join().toUpperCase();
    }
    return substring(0, 2).toUpperCase();
  }
}
