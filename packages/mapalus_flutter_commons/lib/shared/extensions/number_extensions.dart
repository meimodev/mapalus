import 'package:intl/intl.dart';

extension ExtensionDouble on num {
  num toUnitMultiplicationOf(num number) {
    if (this == 0) return 0;
    if (number == 0) return 0;
    final result = (this / number).ceil();
    if (result < 1) return 1;
    return result;
  }

  String toStringWithoutPointZeroTrail() {
    final str = toString();
    final isContainPointZeroTrail = str.substring(str.length - 2) == ".0";
    if (isContainPointZeroTrail) {
      return str.substring(0, str.length - 2);
    }
    return str;
  }

  String toKilogram({bool accurate = false}) => accurate
      ? "${(this / 1000).toStringAsFixed(1)} Kg"
      : "± ${(this / 1000).ceil().toFormatThousand} Kg";

  String formatNumberToCurrency({bool canBeFree = false}) {
    var number = this;
    if (number <= 0) {
      number = 0;
    }
    if (number == 0) {
      if (canBeFree) {
        return "Gratis";
      }
      return "-";
    }
    final f = NumberFormat('#,###');
    final s = "Rp. ${f.format(number)}".replaceAll(",", ".");
    return s;
  }

  /// For a balance, which can be zero or a debt. [plus] marks what was added.
  String formatBalance({bool plus = false}) {
    if (this == 0) return 'Rp. 0';
    final sign = this < 0 ? '-' : (plus ? '+' : '');
    return '$sign${abs().formatNumberToCurrency()}';
  }

  String get toFormatThousand {
    final f = NumberFormat('#,###');
    return f.format(this).replaceAll(",", ".");
  }
}
