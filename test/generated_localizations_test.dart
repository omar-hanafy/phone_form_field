import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phone_form_field/src/localization/generated/phone_field_localization_impl.dart';

void main() {
  test('the generated delegate supports Korean', () async {
    const korean = Locale('ko');
    expect(PhoneFieldLocalizationImpl.supportedLocales, contains(korean));
    expect(PhoneFieldLocalizationImpl.delegate.isSupported(korean), isTrue);
    final localization = await PhoneFieldLocalizationImpl.delegate.load(korean);
    expect(localization.phoneNumber, '핸드폰 번호');
  });

  test('the Persian selection label includes the country and dial code',
      () async {
    final localization = await PhoneFieldLocalizationImpl.delegate.load(
      const Locale('fa'),
    );
    expect(
      localization.selectACountrySemanticLabel('ایران', '+98'),
      'یک کشور را انتخاب کن. انتخاب فعلی: ایران +98',
    );
  });
}
