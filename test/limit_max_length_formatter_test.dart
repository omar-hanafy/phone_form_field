import 'package:flutter_test/flutter_test.dart';
import 'package:phone_form_field/src/validation/limit_max_length_formatter.dart';

void main() {
  group('LimitMaxLengthFormatter', () {
    test('supports Arabic-Indic digits when applying max length', () {
      final formatter = LimitMaxLengthFormatter(3);
      final result = formatter.formatEditUpdate(
        const TextEditingValue(),
        const TextEditingValue(text: '١٢٣٤'),
      );

      expect(result.text, '١٢٣');
      expect(result.selection.extentOffset, 3);
    });

    test('supports Eastern Arabic-Indic digits when applying max length', () {
      final formatter = LimitMaxLengthFormatter(3);
      final result = formatter.formatEditUpdate(
        const TextEditingValue(),
        const TextEditingValue(text: '۱۲۳۴'),
      );

      expect(result.text, '۱۲۳');
      expect(result.selection.extentOffset, 3);
    });
  });
}
