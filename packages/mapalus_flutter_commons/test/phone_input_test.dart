import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

void main() {
  group('phoneCleanUseCountryCode → E.164', () {
    const expected = '+6281234567890';
    test('leading 0', () {
      expect('081234567890'.phoneCleanUseCountryCode, expected);
    });
    test('bare national (no 0)', () {
      expect('81234567890'.phoneCleanUseCountryCode, expected);
    });
    test('leading 62', () {
      expect('6281234567890'.phoneCleanUseCountryCode, expected);
    });
    test('already E.164', () {
      expect('+6281234567890'.phoneCleanUseCountryCode, expected);
    });
    test('spaced national', () {
      expect('0812 3456 7890'.phoneCleanUseCountryCode, expected);
    });
    test('spaced + dashed E.164', () {
      expect('+62 812-3456-7890'.phoneCleanUseCountryCode, expected);
    });
  });

  group('phoneNationalDigits', () {
    test('strips 0 and spaces', () {
      expect('0812 3456 7890'.phoneNationalDigits, '81234567890');
    });
    test('strips +62', () {
      expect('+6281234567890'.phoneNationalDigits, '81234567890');
    });
  });

  group('IndonesianPhoneInputFormatter — 3-4-4 grouping', () {
    const f = IndonesianPhoneInputFormatter();

    String fmt(String raw) {
      final out = f.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: raw,
          selection: TextSelection.collapsed(offset: raw.length),
        ),
      );
      return out.text;
    }

    test('full 11-digit national', () {
      expect(fmt('81234567890'), '812 3456 7890');
    });
    test('partial 3', () {
      expect(fmt('812'), '812');
    });
    test('partial 6', () {
      expect(fmt('812345'), '812 345');
    });
    test('strips letters, keeps digits', () {
      expect(fmt('8a1b2'), '812');
    });
    test('caret ends after last digit', () {
      final out = f.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '81234',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(out.text, '812 34');
      expect(out.selection.baseOffset, out.text.length);
    });
  });
}
