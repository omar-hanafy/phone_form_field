import 'package:flutter/services.dart';
import 'package:phone_form_field/src/validation/allowed_characters.dart';

class LimitMaxLengthFormatter extends TextInputFormatter {
  final int maxLength;

  LimitMaxLengthFormatter(this.maxLength);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    String rawInput = newValue.text.replaceAll(
      RegExp('[^${AllowedCharacters.digits}]'),
      '',
    );

    if (rawInput.length > maxLength) {
      rawInput = rawInput.substring(0, maxLength);
      return newValue.copyWith(
        text: rawInput,
        selection: TextSelection.collapsed(offset: rawInput.length),
      );
    }

    return newValue;
  }
}
