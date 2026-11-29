part of 'phone_form_field.dart';

typedef _PhoneInputSnapshot = ({
  PhoneNumber number,
  PhoneNumber? localInput,
  TextEditingValue editor,
  bool hasEditingValue,
});

class PhoneController extends ChangeNotifier {
  /// focus node of the national number
  // final FocusNode focusNode;
  final PhoneNumber initialValue;
  PhoneNumber _value;
  // The constructor/reset value is supplied verbatim. After an edit, writing
  // the emitted value back must leave the active text and selection intact.
  bool _hasEditingValue = false;
  PhoneNumber? _resettingTo;
  // A valid local abbreviation can have an area code added by the parser.
  // Keep the user's digits available for subsequent edits and country changes.
  PhoneNumber? _localInput;
  PhoneNumber get _inputNumber => _localInput ?? _value;

  PhoneNumber get value => _value;

  set value(PhoneNumber phoneNumber) {
    if ((_hasEditingValue || _resettingTo == phoneNumber) &&
        phoneNumber == _value) {
      return;
    }
    _acceptNationalInput(
      AllowedCharacters.normalize(phoneNumber.nsn),
      phoneNumber.isoCode,
    );
    _changeFormattedNationalNumber(_formatForInput(_inputNumber));
    notifyListeners();
  }

  _PhoneInputSnapshot get _snapshot => (
        number: _value,
        localInput: _localInput,
        editor: _formattedNationalNumberController.value,
        hasEditingValue: _hasEditingValue,
      );

  static _PhoneInputSnapshot _initialSnapshot(PhoneNumber number) => (
        number: number,
        localInput: null,
        editor: TextEditingValue(text: _formatForInput(number)),
        hasEditingValue: false,
      );

  void _restoreForForm(_PhoneInputSnapshot snapshot, VoidCallback resetForm) {
    _resettingTo = snapshot.number;
    try {
      _value = snapshot.number;
      _localInput = snapshot.localInput;
      _hasEditingValue = snapshot.hasEditingValue;
      _formattedNationalNumberController.value = snapshot.editor;
      // Synchronize Flutter's FormField before publishing the controller change.
      resetForm();
      if (_value == snapshot.number) notifyListeners();
    } finally {
      _resettingTo = null;
    }
  }

  /// text editing controller of the nsn ( where user types the phone number )
  late final TextEditingController _formattedNationalNumberController;
  PhoneController({
    this.initialValue = const PhoneNumber(isoCode: IsoCode.US, nsn: ''),
  })  : _value = initialValue,
        _formattedNationalNumberController = TextEditingController(
          text: _formatForInput(initialValue),
        );

  // The country button already displays the calling code.
  static String _formatForInput(PhoneNumber number) =>
      number.format(format: PhoneNumberFormat.nsn);

  dynamic changeCountry(IsoCode isoCode) {
    _acceptNationalInput(
        AllowedCharacters.normalize(_inputNumber.nsn), isoCode);
    _changeFormattedNationalNumber(_formatForInput(_inputNumber));
    notifyListeners();
  }

  dynamic changeNationalNumber(String? text) {
    text = text ?? '';
    final oldFormattedText = _formatForInput(_inputNumber);
    var newFormattedText = text;

    bool isDeleting = text.length < oldFormattedText.length;

    final normalized = AllowedCharacters.normalize(text);
    if (normalized.startsWith('+')) {
      final phoneNumber = _tryParseWithPlus(normalized);
      // if we could parse the phone number we can change the value inside
      // the national number field to remove the "+ country dial code"
      if (phoneNumber != null) {
        _value = phoneNumber;
        _localInput = null;
        newFormattedText = _formatForInput(_value);
      }
    } else if (isDeleting &&
        text.startsWith(
            RegExp('^\\([${AllowedCharacters.digits}]+(?!.*\\))'))) {
      // Handle case where the phone number contains an area code such as (416), and user has begun to delete it, i.e. the text input is now (416.
      // We need to skip parsing/formatting here, else the parentheses will be added back
    } else {
      _acceptNationalInput(normalized, _value.isoCode);
      newFormattedText = _formatForInput(_inputNumber);
    }
    _changeFormattedNationalNumber(newFormattedText);
    _hasEditingValue = true;
    notifyListeners();
  }

  void _changeFormattedNationalNumber(String newFormattedText) {
    if (newFormattedText != _formattedNationalNumberController.text) {
      _formattedNationalNumberController.value = TextEditingValue(
        text: newFormattedText,
        selection: _computeSelection(
            _formattedNationalNumberController.text, newFormattedText),
      );
    }
  }

  TextSelection _computeSelection(String originalText, String newText) {
    final selection = _formattedNationalNumberController.selection;
    if (!selection.isValid) return selection;
    if (selection.isCollapsed &&
        selection.extentOffset == originalText.length) {
      return TextSelection.collapsed(
          offset: newText.length, affinity: selection.affinity);
    }

    final regrouped = AllowedCharacters.normalize(originalText) ==
        AllowedCharacters.normalize(newText);
    int adjustedOffset(int offset) {
      if (offset == originalText.length) return newText.length;
      if (!regrouped) return offset.clamp(0, newText.length);
      var remaining =
          AllowedCharacters.normalize(originalText.substring(0, offset)).length;
      if (remaining == 0) return 0;
      for (var index = 0; index < newText.length; index++) {
        if (AllowedCharacters.isDialCharacter(newText[index])) {
          remaining--;
          if (remaining == 0) return index + 1;
        }
      }
      return newText.length;
    }

    return selection.copyWith(
      baseOffset: adjustedOffset(selection.baseOffset),
      extentOffset: adjustedOffset(selection.extentOffset),
    );
  }

  void _acceptNationalInput(String normalized, IsoCode isoCode) {
    final parsed = _parseForEditing(normalized, destination: isoCode);
    _value = parsed;
    _hasEditingValue = true;
    // A local abbreviation expands by adding an area code in front of every
    // digit the user typed. Other numbering-plan transformations use the
    // parser's normal national display, including domestic mobile prefixes.
    final expandsLocalNumber = parsed.nsn.length > normalized.length &&
        parsed.nsn.endsWith(normalized);
    _localInput = expandsLocalNumber
        ? PhoneNumber(isoCode: parsed.isoCode, nsn: normalized)
        : null;
  }

  static PhoneNumber _parseForEditing(String normalized,
      {IsoCode? destination}) {
    try {
      return PhoneNumber.parse(normalized, destinationCountry: destination);
    } on PhoneNumberException catch (error) {
      if (error.code != Code.inputIsTooLong) rethrow;
    }

    // Keep oversized input editable and invalid. Use an E.164-length sample
    // only to look up the international destination, retaining every NSN digit.
    final digits = normalized.replaceAll('+', '');
    if (destination == null) {
      const maxE164Digits = 15;
      final country =
          PhoneNumber.parse('+${digits.substring(0, maxE164Digits)}');
      return PhoneNumber(
        isoCode: country.isoCode,
        nsn: digits.substring(country.countryCode.length),
      );
    }

    final countryCode = PhoneNumber(isoCode: destination, nsn: '').countryCode;
    for (final prefix in ['00$countryCode', '011$countryCode']) {
      if (digits.startsWith(prefix)) {
        return PhoneNumber(
            isoCode: destination, nsn: digits.substring(prefix.length));
      }
    }
    return PhoneNumber(isoCode: destination, nsn: digits);
  }

  PhoneNumber? _tryParseWithPlus(String normalized) {
    try {
      return _parseForEditing(normalized);
      // parsing "+", a country code won't be found
    } on PhoneNumberException {
      return null;
    }
  }

  dynamic selectNationalNumber() {
    _formattedNationalNumberController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _formattedNationalNumberController.value.text.length,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _formattedNationalNumberController.dispose();
    super.dispose();
  }
}
