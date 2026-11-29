import 'dart:ui' as ui;

import 'package:circle_flags/circle_flags.dart';
import 'package:phone_form_field/src/legacy_material.dart';
import 'package:flutter/services.dart';
import 'package:country_selector/country_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phone_form_field/phone_form_field.dart';
import 'package:phone_form_field/src/localization/generated/phone_field_localization_impl_en.dart';

void main() {
  group('PhoneFormField', () {
    final formKey = GlobalKey<FormState>();
    final phoneKey = GlobalKey<FormFieldState<PhoneNumber>>();

    Widget getWidget({
      Function(PhoneNumber?)? onChanged,
      Function(PhoneNumber?)? onSaved,
      Function(PointerDownEvent)? onTapOutside,
      Function(PointerUpEvent)? onTapUpOutside,
      PhoneNumber? initialValue,
      InputDecoration decoration = const InputDecoration(),
      PhoneController? controller,
      FocusNode? focusNode,
      bool showFlagInInput = true,
      bool showDialCode = true,
      bool showDropdownIcon = true,
      PhoneNumberInputValidator Function(BuildContext)? validatorBuilder,
      bool enabled = true,
      bool limitLength = false,
      bool readOnly = false,
      bool canRequestFocus = true,
      bool isCountryButtonPersistent = true,
      TextDirection hostTextDirection = TextDirection.ltr,
      TextDirection? textDirection,
      Widget Function(BuildContext, EditableTextState)? contextMenuBuilder,
    }) =>
        MaterialApp(
          localizationsDelegates: PhoneFieldLocalization.delegates,
          supportedLocales: const [Locale('en')],
          home: Directionality(
            textDirection: hostTextDirection,
            child: Scaffold(
              body: Builder(builder: (context) {
                return Form(
                  key: formKey,
                  child: PhoneFormField(
                    key: phoneKey,
                    initialValue: initialValue,
                    decoration: decoration,
                    onChanged: onChanged,
                    onSaved: onSaved,
                    onTapOutside: onTapOutside,
                    onTapUpOutside: onTapUpOutside,
                    countryButtonStyle: CountryButtonStyle(
                      showFlag: showFlagInInput,
                      showDialCode: showDialCode,
                      showDropdownIcon: showDropdownIcon,
                    ),
                    controller: controller,
                    focusNode: focusNode,
                    validator: validatorBuilder?.call(context),
                    enabled: enabled,
                    readOnly: readOnly,
                    canRequestFocus: canRequestFocus,
                    isCountryButtonPersistent: isCountryButtonPersistent,
                    textDirection: textDirection,
                    contextMenuBuilder: contextMenuBuilder,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    shouldLimitLengthByCountry: limitLength,
                  ),
                );
              }),
            ),
          ),
        );

    testWidgets(
        'the accessible phone textbox keeps its identity across validation',
        (tester) async {
      final controller = PhoneController(
        initialValue: const PhoneNumber(isoCode: IsoCode.TT, nsn: ''),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(getWidget(
        controller: controller,
        decoration: const InputDecoration(labelText: 'Phone number'),
        validatorBuilder: (context) => PhoneValidator.validMobile(context),
      ));
      final field = find.byType(TextField);
      await tester.showKeyboard(field);
      await tester.pumpAndSettle();
      final textbox = find.semantics.byPredicate(
        (node) => node.getSemanticsData().flagsCollection.isTextField,
      );
      final initial = textbox.evaluate().single;
      final id = initial.id;
      final emptyValue = initial.value;

      Future<void> checkEdit(String input, String display,
          ui.SemanticsValidationResult result) async {
        await tester.enterText(field, input);
        await tester.pumpAndSettle();
        final node = textbox.evaluate().single;
        expect(node.id, id);
        expect(node.label, 'Phone number');
        expect(node.value, display);
        expect(node.validationResult, result);
        final error = PhoneFieldLocalizationImplEn().invalidMobilePhoneNumber;
        // Flutter exposes the localized error as a textbox hint or a separate
        // live announcement, depending on the SDK.
        final announcesError = find.semantics.byPredicate((entry) =>
            entry.hint.contains(error) || entry.label.contains(error));
        expect(announcesError.evaluate().isNotEmpty,
            result == ui.SemanticsValidationResult.invalid);
        expect(
            find.semantics
                .byLabel(RegExp('Select a country.*Trinidad and Tobago')),
            findsOne);
      }

      await checkEdit('8', '(8', ui.SemanticsValidationResult.invalid);
      expect(emptyValue, isEmpty);
      await checkEdit(
          '8682911234', '(868) 291-1234', ui.SemanticsValidationResult.valid);
      await checkEdit('', '', ui.SemanticsValidationResult.valid);
    });

    testWidgets('Should display input', (tester) async {
      await tester.pumpWidget(
        getWidget(initialValue: PhoneNumber.parse('+33')),
      );
      expect(find.byType(PhoneFormField), findsOneWidget);
    });

    testWidgets('Should display country code', (tester) async {
      await tester.pumpWidget(getWidget());
      expect(find.byType(CountryButton), findsWidgets);
    });

    testWidgets('Should display flag', (tester) async {
      await tester.pumpWidget(getWidget());
      final countryButtonFinder = find.byType(CountryButton);

      expect(
        find.descendant(
          of: countryButtonFinder,
          matching: find.byType(CircleFlag),
        ),
        findsOneWidget,
      );

      expect(
        find.descendant(
          of: countryButtonFinder,
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );
    });

    testWidgets(
        'Should not show country selection when disabled and country chip is tapped',
        (tester) async {
      await tester.pumpWidget(getWidget(enabled: false));
      final countryChip =
          tester.widget<CountryButton>(find.byType(CountryButton));
      expect(countryChip.enabled, false);

      await tester.tap(find.byType(CountryButton), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(CountrySelectorSheet), findsNothing);
      expect(find.byType(CountrySelectorPage), findsNothing);
    });

    group('Country code', () {
      testWidgets('Should open dialog when country code is clicked',
          (tester) async {
        await tester.pumpWidget(getWidget());
        expect(find.byType(CountrySelectorPage), findsNothing);
        await tester.tap(find.byType(PhoneFormField));
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byType(CountryButton));
        await tester.pumpAndSettle();
        expect(find.byType(CountrySelectorPage), findsOneWidget);
      });

      testWidgets('Should grey scale flag when disabled', (tester) async {
        await tester.pumpWidget(getWidget(enabled: false));
        final colorFil = find.byType(ColorFiltered);
        expect(colorFil, findsOne);

        expect(
          find.descendant(
            of: colorFil,
            matching: find.byType(CircleFlag),
          ),
          findsOneWidget,
        );
      });

      testWidgets('Should hide flag', (tester) async {
        await tester.pumpWidget(getWidget(showFlagInInput: false));
        expect(find.byType(CircleFlag), findsNothing);
      });

      testWidgets('Should format phone number', (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse(
          '',
          destinationCountry: IsoCode.FR,
        );

        await tester.pumpWidget(getWidget(initialValue: phoneNumber));
        await tester.pump(const Duration(seconds: 1));
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '677777777');
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('6 77 77 77 77'), findsOneWidget);
      });

      testWidgets('Can delete phone number', (tester) async {
        final controller = PhoneController(
          initialValue: PhoneNumber.parse('+64'),
        );

        await tester.pumpWidget(getWidget(controller: controller));
        await tester.pump(const Duration(seconds: 1));
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '+64210000000');
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('+ 64'), findsOneWidget);
        expect(find.text('210 000 000'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();

        expect(controller.value.nsn, equals(''));
        controller.dispose();
      });

      testWidgets('Can delete phone number with area code in parentheses',
          (tester) async {
        final controller = PhoneController(
          initialValue: PhoneNumber.parse('+1'),
        );

        await tester.pumpWidget(getWidget(controller: controller));
        await tester.pump(const Duration(seconds: 1));
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '+14165555555');
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('+ 1'), findsOneWidget);
        expect(find.text('(416) 555-5555'), findsOneWidget);

        // delete all digits up to the area code (416)
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);

        // attempt to delete area code
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);

        expect(find.text('(416'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);

        expect(find.text('(416)'), findsNothing);
        expect(controller.value.nsn, equals(''));
        controller.dispose();
      });

      testWidgets('Can enter phone number with area code', (tester) async {
        final controller = PhoneController(
          initialValue: PhoneNumber.parse('+1'),
        );

        await tester.pumpWidget(getWidget(controller: controller));
        await tester.pump(const Duration(seconds: 1));
        final phoneField = find.byType(PhoneFormField);

        await tester.enterText(phoneField, '(416');

        await tester.pump(const Duration(seconds: 1));

        expect(find.text('+ 1'), findsOneWidget);
        expect(find.text('(416)'), findsOneWidget);
        controller.dispose();
      });

      testWidgets('Should show dial code when showDialCode is true',
          (tester) async {
        PhoneNumber phoneNumber = PhoneNumber.parse('+33');

        await tester.pumpWidget(
          getWidget(
            initialValue: phoneNumber,
            showDialCode: true,
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('+ 33'), findsOneWidget);
      });

      testWidgets('Should hide dial code when showDialCode is false',
          (tester) async {
        PhoneNumber phoneNumber = PhoneNumber.parse('+33');

        await tester.pumpWidget(
          getWidget(
            initialValue: phoneNumber,
            showDialCode: false,
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('+ 33'), findsNothing);
      });
    });

    testWidgets('Should hide dropdown icon when showDropDownIcon is false',
        (tester) async {
      await tester.pumpWidget(getWidget(showDropdownIcon: false));
      expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
    });

    testWidgets('Should display initial value', (tester) async {
      await tester.pumpWidget(
        getWidget(
          initialValue: PhoneNumber.parse('+33478787827'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('+ 33'), findsWidgets);
      expect(find.text('4 78 78 78 27'), findsOneWidget);
    });

    testWidgets('Should change value of controller', (tester) async {
      final controller = PhoneController(
        initialValue: PhoneNumber.parse('+1'),
      );
      PhoneNumber? newValue;
      controller.addListener(() {
        newValue = controller.value;
      });
      await tester.pumpWidget(getWidget(controller: controller));
      final phoneField = find.byType(PhoneFormField);
      await tester.tap(phoneField);
      // non digits should not work
      await tester.enterText(phoneField, '123456789');
      expect(
        newValue,
        equals(PhoneNumber.parse('+1 123456789')),
      );
      controller.dispose();
    });

    testWidgets('Should get value of controller as initial value',
        (tester) async {
      final controller = PhoneController();
      final phoneNumber = PhoneNumber.parse('+33488997722');
      controller.value = phoneNumber;
      await tester.pumpWidget(getWidget(controller: controller));

      final PhoneFormFieldState phoneFieldState =
          tester.state(find.byType(PhoneFormField));
      expect(phoneFieldState.value, equals(phoneNumber));
      controller.dispose();
    });

    testWidgets('Should change value of input when controller changes',
        (tester) async {
      final controller = PhoneController();
      await tester.pumpWidget(getWidget(controller: controller));
      controller.value = PhoneNumber.parse('+33488997722');

      await tester.pumpAndSettle();

      expect(find.text('+ 33'), findsWidgets);
      expect(find.text('4 88 99 77 22'), findsOneWidget);
      controller.dispose();
    });

    testWidgets(
        'Should change value of country code chip when full number copy pasted',
        (tester) async {
      final controller = PhoneController();
      // ignore: unused_local_variable
      PhoneNumber? newValue;
      controller.addListener(() {
        newValue = controller.value;
      });
      await tester.pumpWidget(getWidget(controller: controller));
      final phoneField = find.byType(PhoneFormField);
      await tester.tap(phoneField);
      // non digits should not work
      await tester.enterText(phoneField, '+33 0488 99 77 22');
      await tester.pump();
      expect(controller.value.isoCode, equals(IsoCode.FR));
      expect(controller.value.nsn, equals('488997722'));
      controller.dispose();
    });

    testWidgets('Should call onChange', (tester) async {
      bool changed = false;
      PhoneNumber? phoneNumber =
          PhoneNumber.parse('', destinationCountry: IsoCode.FR);
      void onChanged(PhoneNumber? p) {
        changed = true;
        phoneNumber = p;
      }

      await tester.pumpWidget(
        getWidget(
          initialValue: phoneNumber,
          onChanged: onChanged,
        ),
      );
      final phoneField = find.byType(PhoneFormField);
      await tester.tap(phoneField);
      // non digits should not work
      await tester.enterText(phoneField, 'aaa');
      await tester.pump(const Duration(seconds: 1));
      expect(changed, equals(false));
      await tester.enterText(phoneField, '123');
      await tester.pump(const Duration(seconds: 1));
      expect(changed, equals(true));
      expect(
        phoneNumber,
        equals(PhoneNumber.parse('123', destinationCountry: IsoCode.FR)),
      );
    });

    testWidgets('Should call onChange when countryCode updated',
        (tester) async {
      bool changed = false;
      PhoneNumber? phoneNumber =
          PhoneNumber.parse('', destinationCountry: IsoCode.FR);
      void onChanged(PhoneNumber? p) {
        changed = true;
        phoneNumber = p;
      }

      await tester.pumpWidget(
        getWidget(
          initialValue: phoneNumber,
          onChanged: onChanged,
        ),
      );
      await tester.tap(find.byType(CountryButton));
      await tester.pumpAndSettle();
      expect(find.byType(CountrySelectorPage), findsOneWidget);
      await tester.tap(find.byType(ListTile).first);
      expect(changed, equals(true));
      expect(
        phoneNumber,
        equals(PhoneNumber.parse('', destinationCountry: IsoCode.AF)),
      );
    });

    group('validator', () {
      testWidgets(
          'Should display invalid message when PhoneValidator.valid is used '
          'and the phone number is invalid', (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse('+33');
        await tester.pumpWidget(
          getWidget(
            initialValue: phoneNumber,
            validatorBuilder: (context) => PhoneValidator.valid(context),
          ),
        );
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '9984');
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(
          find.text(PhoneFieldLocalizationImplEn().invalidPhoneNumber),
          findsOneWidget,
        );
      });

      testWidgets(
          'Should display invalid mobile phone when PhoneValidator.validMobile'
          ' is used and the phone number is not a mobile phone number',
          (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse('+33');
        await tester.pumpWidget(getWidget(
          initialValue: phoneNumber,
          validatorBuilder: (context) => PhoneValidator.validMobile(context),
        ));
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '6 99 99 99 99');
        await tester.pumpAndSettle();
        expect(
          find.text(PhoneFieldLocalizationImplEn().invalidMobilePhoneNumber),
          findsNothing,
        );
        await tester.enterText(phoneField, '777');
        await tester.pumpAndSettle();
        expect(
          find.text(PhoneFieldLocalizationImplEn().invalidMobilePhoneNumber),
          findsOneWidget,
        );
      });

      testWidgets(
          'Should display invalid fixed line phone when PhoneValidator.validFixedLine'
          ' is used and the phone number is not a fixed line phone number',
          (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse('+32');
        await tester.pumpWidget(getWidget(
          initialValue: phoneNumber,
          validatorBuilder: (context) => PhoneValidator.validFixedLine(context),
        ));
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '67777777');
        await tester.pumpAndSettle();
        expect(
          find.text(PhoneFieldLocalizationImplEn().invalidFixedLinePhoneNumber),
          findsNothing,
        );
        await tester.enterText(phoneField, '777');
        await tester.pumpAndSettle();
        expect(
          find.text(PhoneFieldLocalizationImplEn().invalidFixedLinePhoneNumber),
          findsOneWidget,
        );
      });

      testWidgets(
          'should display error when PhoneValidator.required is used and the nsn is empty',
          (WidgetTester tester) async {
        final controller =
            PhoneController(initialValue: PhoneNumber.parse('+32 444'));
        await tester.pumpWidget(getWidget(
          controller: controller,
          validatorBuilder: (context) => PhoneValidator.required(context),
        ));
        controller.changeNationalNumber('');
        await tester.pumpAndSettle();

        expect(
          find.text(PhoneFieldLocalizationImplEn().requiredPhoneNumber),
          findsOneWidget,
        );
        controller.dispose();
      });

      testWidgets(
        'should show error message when PhoneValidator.validCountry '
        'is used and the current country is invalid',
        (WidgetTester tester) async {
          final controller =
              PhoneController(initialValue: PhoneNumber.parse('+32 444'));
          await tester.pumpWidget(getWidget(
            controller: controller,
            validatorBuilder: (context) =>
                PhoneValidator.validCountry(context, [IsoCode.FR, IsoCode.BE]),
          ));
          controller.changeCountry(IsoCode.US);
          await tester.pumpAndSettle();
          expect(
            find.text(PhoneFieldLocalizationImplEn().invalidCountry),
            findsOneWidget,
          );
          controller.dispose();
        },
      );

      testWidgets('should validate against all validators when compose is used',
          (WidgetTester tester) async {
        bool first = false;
        bool second = false;
        bool last = false;

        final validator = PhoneValidator.compose([
          (PhoneNumber? p) {
            first = true;
            return null;
          },
          (PhoneNumber? p) {
            second = true;
            return null;
          },
          (PhoneNumber? p) {
            last = true;
            return null;
          },
        ]);

        await tester.pumpWidget(
          getWidget(
            initialValue: PhoneNumber.parse('+33'),
            validatorBuilder: (context) => validator,
          ),
        );
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '9999');
        await tester.pumpAndSettle();
        expect(first, isTrue);
        expect(second, isTrue);
        expect(last, isTrue);
      });

      testWidgets(
          'should stop and return first validator failure when compose is used',
          (WidgetTester tester) async {
        bool firstValidationDone = false;
        bool lastValidationDone = false;
        final validator = PhoneValidator.compose([
          (PhoneNumber? p) {
            firstValidationDone = true;
            return null;
          },
          (PhoneNumber? p) {
            return 'validation failed';
          },
          (PhoneNumber? p) {
            lastValidationDone = true;
            return null;
          },
        ]);
        await tester.pumpWidget(
          getWidget(
            initialValue: PhoneNumber.parse('+33'),
            validatorBuilder: (context) => validator,
          ),
        );
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '9999');
        await tester.pumpAndSettle();

        expect(find.text('validation failed'), findsOneWidget);
        expect(firstValidationDone, isTrue);
        expect(lastValidationDone, isFalse);
      });
    });

    testWidgets(
        'preserves overlength national input and recovers after editing',
        (tester) async {
      const allDigits = '234567890123456789012';
      final controller = PhoneController(
        initialValue: const PhoneNumber(isoCode: IsoCode.FR, nsn: ''),
      );
      addTearDown(controller.dispose);
      final changes = <PhoneNumber?>[];
      await tester.pumpWidget(getWidget(
        controller: controller,
        onChanged: changes.add,
      ));

      final input = find.byType(TextField);
      await tester.enterText(input, '٢٣٤٥٦٧٨٩٠ ١٢٣٤٥٦٧٨٩٠١٢');
      await tester.pump();

      const expected = PhoneNumber(isoCode: IsoCode.FR, nsn: allDigits);
      expect(tester.takeException(), isNull);
      expect(controller.value, expected);
      expect(changes.last, expected);
      final editor = tester.widget<TextField>(input).controller!;
      expect(editor.text, allDigits);
      expect(editor.selection.extentOffset, allDigits.length);

      controller.changeCountry(IsoCode.BE);
      await tester.pump();
      expect(controller.value,
          const PhoneNumber(isoCode: IsoCode.BE, nsn: allDigits));
      expect(editor.text, allDigits);

      const assigned =
          PhoneNumber(isoCode: IsoCode.FR, nsn: '3333333333333333333333');
      controller.value = assigned;
      await tester.pump();
      expect(controller.value, assigned);
      expect(editor.text, assigned.nsn);

      await tester.enterText(input, '677777777');
      await tester.pump();
      expect(controller.value.nsn, '677777777');
      expect(editor.text, '6 77 77 77 77');
    });

    testWidgets('preserves recognized overlength international pastes',
        (tester) async {
      final controller = PhoneController();
      addTearDown(controller.dispose);
      final changes = <PhoneNumber?>[];
      await tester.pumpWidget(getWidget(
        controller: controller,
        onChanged: changes.add,
      ));

      final input = find.byType(TextField);
      const digits = '23456789012345678901';
      await tester.enterText(input, '+33 $digits');
      await tester.pump();

      const expected = PhoneNumber(isoCode: IsoCode.FR, nsn: digits);
      expect(tester.takeException(), isNull);
      expect(controller.value, expected);
      expect(changes.last, expected);
      final editor = tester.widget<TextField>(input).controller!;
      expect(editor.text, digits);
      expect(editor.selection.extentOffset, digits.length);

      await tester.enterText(input, '+999$digits');
      await tester.pump();
      expect(controller.value, expected);
      expect(editor.text, '+999$digits');
    });

    testWidgets('typing and pasting yield the same Trinidad and Tobago number',
        (tester) async {
      final controller = PhoneController(
        initialValue:
            PhoneNumber.parse('8002345', destinationCountry: IsoCode.TT),
      );
      addTearDown(controller.dispose);
      final changes = <PhoneNumber?>[];
      await tester.pumpWidget(getWidget(
        controller: controller,
        onChanged: (value) {
          changes.add(value);
          if (value != null) controller.value = value;
        },
      ));
      final field = find.byType(TextField);
      final editor = tester.widget<TextField>(field).controller!;
      await tester.enterText(field, '');
      await tester.showKeyboard(field);

      const number = '8002345678';
      for (var index = 0; index < number.length; index++) {
        final text = editor.text + number[index];
        tester.testTextInput.updateEditingValue(TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ));
        await tester.pump();
        expect(editor.text.replaceAll(RegExp(r'\D'), ''),
            number.substring(0, index + 1));
        expect(editor.selection.extentOffset, editor.text.length);
        if (index == 6) {
          expect(changes.last,
              PhoneNumber.parse('8002345', destinationCountry: IsoCode.TT));
          expect(changes.last!.isValid(), isTrue);
        }
      }
      final typed = controller.value;
      expect(typed, const PhoneNumber(isoCode: IsoCode.TT, nsn: number));
      expect(typed.isValid(), isTrue);
      final typedText = editor.text;

      await tester.enterText(field, '');
      await tester.enterText(field, number);
      expect(controller.value, typed);
      expect(editor.text, typedText);

      await tester.enterText(field, '8002345');
      expect(controller.value, controller.initialValue);
      formKey.currentState!.reset();
      await tester.pump();
      expect(editor.text.replaceAll(RegExp(r'\D'), ''),
          controller.initialValue.nsn);
    });

    testWidgets('regrouping a local draft preserves the caret between digits',
        (tester) async {
      final controller = PhoneController(
        initialValue: const PhoneNumber(isoCode: IsoCode.TT, nsn: ''),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(getWidget(controller: controller));
      final field = find.byType(TextField);
      final editor = tester.widget<TextField>(field).controller!;
      await tester.enterText(field, '8002345');
      final fourthDigit = editor.text.indexOf('2');
      editor.selection = TextSelection.collapsed(offset: fourthDigit);
      for (final digit in ['9', '8']) {
        final offset = editor.selection.extentOffset;
        tester.testTextInput.updateEditingValue(TextEditingValue(
          text: editor.text.replaceRange(offset, offset, digit),
          selection: TextSelection.collapsed(offset: offset + 1),
        ));
        await tester.pump();
      }
      expect(editor.text.replaceAll(RegExp(r'\D'), ''), '800982345');
      expect(controller.value.nsn, '800982345');
      expect(
          editor.text
              .substring(0, editor.selection.extentOffset)
              .replaceAll(RegExp(r'\D'), ''),
          '80098');
    });

    testWidgets(
        'assigning a local number normalizes it regardless of prior text',
        (tester) async {
      const local = PhoneNumber(isoCode: IsoCode.TT, nsn: '8002345');
      final expected =
          PhoneNumber.parse(local.nsn, destinationCountry: IsoCode.TT);
      final controller = PhoneController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(getWidget(controller: controller));
      final editor =
          tester.widget<TextField>(find.byType(TextField)).controller!;

      controller.value = local;
      expect(controller.value, expected);
      final assignedText = editor.text;
      await tester.enterText(find.byType(TextField), '8002345');
      controller.value = local;
      expect(controller.value, expected);
      expect(editor.text, assignedText);
    });

    testWidgets('mixed and fullwidth digits reach the same national value',
        (tester) async {
      final controller = PhoneController(
        initialValue: const PhoneNumber(isoCode: IsoCode.FR, nsn: ''),
      );
      addTearDown(controller.dispose);
      final changes = <PhoneNumber?>[];
      await tester.pumpWidget(
          getWidget(controller: controller, onChanged: changes.add));
      final field = find.byType(TextField);
      final editor = tester.widget<TextField>(field).controller!;
      const expected = PhoneNumber(isoCode: IsoCode.FR, nsn: '677777777');
      for (final input in ['6７7777777', '＋３３ ６７７７７７７７７']) {
        await tester.enterText(field, input);
        await tester.pump();
        expect(controller.value, expected);
        expect(changes.last, expected);
        expect(controller.value.isValid(), isTrue);
        expect(editor.text, '6 77 77 77 77');
        expect(editor.selection.extentOffset, editor.text.length);
      }
      await tester.enterText(field, '6+77777777');
      expect(editor.text, contains('+'));
      expect(controller.value.isValid(), isFalse);
    });

    testWidgets('Argentine domestic mobile numbers keep national formatting',
        (tester) async {
      final controller = PhoneController(
        initialValue: const PhoneNumber(isoCode: IsoCode.AR, nsn: ''),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(getWidget(controller: controller));
      final field = find.byType(TextField);
      final editor = tester.widget<TextField>(field).controller!;
      await tester.enterText(field, '0343 15 555 1212');
      await tester.pump();
      const expected = PhoneNumber(isoCode: IsoCode.AR, nsn: '93435551212');
      expect(controller.value, expected);
      expect(editor.text, '3435 15-55-1212');
      controller.value = controller.value;
      expect(controller.value, expected);
      expect(editor.text, '3435 15-55-1212');
      controller.changeCountry(IsoCode.FR);
      expect(controller.value,
          PhoneNumber.parse(expected.nsn, destinationCountry: IsoCode.FR));
    });

    for (final initial in [
      const PhoneNumber(isoCode: IsoCode.TT, nsn: '8002345'),
      const PhoneNumber(isoCode: IsoCode.TT, nsn: '8688002345'),
    ]) {
      testWidgets(
          'form reset restores the original model, text and save for ${initial.nsn}',
          (tester) async {
        final controller = PhoneController(initialValue: initial);
        addTearDown(controller.dispose);
        PhoneNumber? saved;
        PhoneNumber? validated;
        await tester.pumpWidget(getWidget(
          controller: controller,
          onSaved: (value) => saved = value,
          validatorBuilder: (_) => (value) {
            validated = value;
            return null;
          },
        ));
        final field = find.byType(TextField);
        final editor = tester.widget<TextField>(field).controller!;
        final firstDisplay = editor.text;
        await tester.enterText(field, '12345');
        formKey.currentState!.reset();
        await tester.pump();
        formKey.currentState!.validate();
        formKey.currentState!.save();
        expect(controller.value, initial);
        expect(saved, initial);
        expect(validated, initial);
        expect(editor.text, firstDisplay);
      });
    }

    testWidgets('reset uses the external value at mount across host rebuilds',
        (tester) async {
      final controller = PhoneController();
      addTearDown(controller.dispose);
      final atMount = PhoneNumber.parse('+33677777777');
      controller.value = atMount;
      PhoneNumber? saved;
      PhoneNumber? validated;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Form(
        key: formKey,
        child: AnimatedBuilder(
          animation: controller,
          builder: (_, __) => PhoneFormField(
            controller: controller,
            onSaved: (value) => saved = value,
            validator: (value) {
              validated = value;
              return null;
            },
          ),
        ),
      ))));
      final field = find.byType(TextField);
      final editor = tester.widget<TextField>(field).controller!;
      final firstDisplay = editor.text;
      await tester.enterText(field, '423456789');
      await tester.pump();
      formKey.currentState!.reset();
      await tester.pump();
      formKey.currentState!.validate();
      formKey.currentState!.save();
      expect(controller.value, atMount);
      expect(saved, atMount);
      expect(validated, atMount);
      expect(editor.text, firstDisplay);
    });

    testWidgets(
        'a controlled malformed paste keeps its emitted model and editing state',
        (tester) async {
      final controller = PhoneController();
      addTearDown(controller.dispose);
      final changes = <PhoneNumber?>[];
      await tester.pumpWidget(getWidget(
          controller: controller,
          onChanged: (value) {
            changes.add(value);
            if (value != null) controller.value = value;
          }));
      final field = find.byType(TextField);
      final editor = tester.widget<TextField>(field).controller!;
      for (final text in ['+33+33677777777', '+33+337']) {
        await tester.enterText(field, text);
        await tester.pump();
        final expected = PhoneNumber.parse(text);
        expect(changes.last, expected);
        expect(controller.value, expected);
        expect(controller.value.isValid(), isFalse);
        expect(editor.text, expected.nsn);
        expect(editor.selection.extentOffset, editor.text.length);
      }
    });

    testWidgets('synchronous form callbacks see the restored controller value',
        (tester) async {
      final atMount = PhoneNumber.parse('+33677777777');
      final controller = PhoneController(initialValue: atMount);
      addTearDown(controller.dispose);
      bool capture = false;
      PhoneNumber? saved;
      PhoneNumber? validated;
      final observed = <List<PhoneNumber?>>[];
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Form(
        key: formKey,
        onChanged: () {
          if (capture) {
            formKey.currentState!.save();
            formKey.currentState!.validate();
            observed.add([controller.value, saved, validated]);
          }
        },
        child: AnimatedBuilder(
          animation: controller,
          builder: (_, __) => PhoneFormField(
            controller: controller,
            onSaved: (value) => saved = value,
            validator: (value) {
              validated = value;
              return null;
            },
          ),
        ),
      ))));
      await tester.enterText(find.byType(TextField), '423456789');
      await tester.pump();
      capture = true;
      formKey.currentState!.reset();
      capture = false;
      expect(observed, isNotEmpty);
      for (final tuple in observed) {
        expect(tuple, [atMount, atMount, atMount]);
      }
    });

    testWidgets('reset restores a local draft that existed before mount',
        (tester) async {
      final controller = PhoneController(
        initialValue: const PhoneNumber(isoCode: IsoCode.TT, nsn: ''),
      )
        ..changeNationalNumber('8002345')
        ..selectNationalNumber();
      addTearDown(controller.dispose);
      await tester.pumpWidget(getWidget(controller: controller));
      final field = find.byType(TextField);
      final editor = tester.widget<TextField>(field).controller!;
      final initialModel = controller.value;
      final initialEditor = editor.value;
      expect(initialEditor.text.replaceAll(RegExp(r'\D'), ''), '8002345');
      await tester.enterText(field, '5551234567');
      formKey.currentState!.reset();
      expect(controller.value, initialModel);
      expect(editor.value, initialEditor);
    });

    for (final replace in [false, true]) {
      testWidgets('reset honors a listener write with replace=$replace',
          (tester) async {
        const initial = PhoneNumber(isoCode: IsoCode.TT, nsn: '8002345');
        final controller = PhoneController(initialValue: initial);
        addTearDown(controller.dispose);
        PhoneNumber? saved;
        await tester.pumpWidget(getWidget(
            controller: controller, onSaved: (value) => saved = value));
        final field = find.byType(TextField);
        await tester.enterText(field, '402345678');
        final replacement = PhoneNumber.parse('+33677777777');
        var calls = 0;
        void resetListener() {
          calls++;
          controller.removeListener(resetListener);
          controller.value = replace ? replacement : controller.value;
        }

        controller.addListener(resetListener);
        formKey.currentState!.reset();
        await tester.pump();
        formKey.currentState!.save();
        final expected = replace ? replacement : initial;
        expect(calls, 1);
        expect(controller.value, expected);
        expect(saved, expected);
        final editor = tester.widget<TextField>(field).controller!;
        expect(editor.text.replaceAll(RegExp(r'\D'), ''), expected.nsn);
      });
    }

    group('Format', () {
      testWidgets('Should format when shouldFormat is true', (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse(
          '',
          destinationCountry: IsoCode.FR,
        );

        await tester.pumpWidget(getWidget(initialValue: phoneNumber));
        await tester.pump(const Duration(seconds: 1));
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '677777777');
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('6 77 77 77 77'), findsOneWidget);
      });
    });

    group('form field', () {
      testWidgets('Should call onSaved', (tester) async {
        bool saved = false;
        PhoneNumber? phoneNumber = PhoneNumber.parse(
          '',
          destinationCountry: IsoCode.FR,
        );
        void onSaved(PhoneNumber? p) {
          saved = true;
          phoneNumber = p;
        }

        await tester.pumpWidget(getWidget(
          initialValue: phoneNumber,
          onSaved: onSaved,
        ));
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '477889922');
        await tester.pump(const Duration(seconds: 1));
        formKey.currentState?.save();
        await tester.pump(const Duration(seconds: 1));
        expect(saved, isTrue);
        expect(
          phoneNumber,
          equals(
            PhoneNumber.parse(
              '477 88 99 22',
              destinationCountry: IsoCode.FR,
            ),
          ),
        );
      });

      testWidgets('Should call onTapOutside', (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse(
          '',
          destinationCountry: IsoCode.FR,
        );

        void onTapOutside(PointerDownEvent event) {
          FocusManager.instance.primaryFocus?.unfocus();
        }

        await tester.pumpWidget(getWidget(
          initialValue: phoneNumber,
          onTapOutside: onTapOutside,
        ));

        final FocusScopeNode primaryFocus =
            FocusManager.instance.primaryFocus as FocusScopeNode;

        // Verify that the PhoneFormField is unfocused
        expect(primaryFocus.focusedChild, isNull);

        // Tap on the PhoneFormField to focus it
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '488 22 33 44');
        await tester.pump(const Duration(seconds: 1));

        // Verify that the PhoneFormField has focus
        expect(primaryFocus.focusedChild, isNotNull);

        // Tap outside the PhoneFormField to unfocus it
        await tester.tap(find.byType(Scaffold));
        await tester.pumpAndSettle();

        // Verify that the PhoneFormField is unfocused
        expect(primaryFocus.focusedChild, isNull);
      });
      testWidgets(
          'Should call onTapOutside not unfocus keyboard if already unfocused',
          (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse(
          '',
          destinationCountry: IsoCode.FR,
        );

        void onTapOutside(PointerDownEvent event) {
          FocusManager.instance.primaryFocus?.unfocus();
        }

        await tester.pumpWidget(getWidget(
          initialValue: phoneNumber,
          onTapOutside: onTapOutside,
        ));

        // Verify that the PhoneFormField is unfocused initially
        expect(
          (FocusManager.instance.primaryFocus as FocusScopeNode).focusedChild,
          isNull,
        );
        // Tap outside the PhoneFormField
        await tester.tap(find.byType(Scaffold));
        await tester.pump();

        // Verify that the PhoneFormField is still unfocused
        expect(
          (FocusManager.instance.primaryFocus as FocusScopeNode).focusedChild,
          isNull,
        );
      });

      // New tests for onTapUpOutside
      testWidgets('Should call onTapUpOutside', (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse(
          '',
          destinationCountry: IsoCode.FR,
        );

        bool called = false;
        void onTapUpOutside(PointerUpEvent event) {
          FocusManager.instance.primaryFocus?.unfocus();
          called = true;
        }

        await tester.pumpWidget(getWidget(
          initialValue: phoneNumber,
          onTapUpOutside: onTapUpOutside,
        ));

        final FocusScopeNode primaryFocus =
            FocusManager.instance.primaryFocus as FocusScopeNode;

        // Verify that the PhoneFormField is unfocused
        expect(primaryFocus.focusedChild, isNull);

        // Tap on the PhoneFormField to focus it
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, '488 22 33 44');
        await tester.pump(const Duration(seconds: 1));

        // Verify that the PhoneFormField has focus
        expect(primaryFocus.focusedChild, isNotNull);

        // Tap outside the PhoneFormField to trigger pointer up outside
        await tester.tap(find.byType(Scaffold));
        await tester.pumpAndSettle();

        // Verify that the PhoneFormField is unfocused and callback was called
        expect(primaryFocus.focusedChild, isNull);
        expect(called, isTrue);
      });

      testWidgets('Should reset with form state', (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse('+32');

        await tester.pumpWidget(getWidget(initialValue: phoneNumber));
        await tester.pump(const Duration(seconds: 1));
        const national = '477 88 99 22';
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, national);
        await tester.pumpAndSettle();
        expect(find.text(national), findsOneWidget);
        formKey.currentState?.reset();
        await tester.pumpAndSettle();
        expect(find.text(national), findsNothing);
      });

      testWidgets(
          'Should cut off the TextField value when limitLength is true and an nsn longer than the limit for the selected country is provided',
          (tester) async {
        PhoneNumber? phoneNumber = PhoneNumber.parse('+32');

        await tester.pumpWidget(
            getWidget(initialValue: phoneNumber, limitLength: true));
        await tester.pump(const Duration(seconds: 1));
        const national = '477 88 99 22';
        const extraNonAllowedNumber = '2';
        final phoneField = find.byType(PhoneFormField);
        await tester.enterText(phoneField, national + extraNonAllowedNumber);
        await tester.pumpAndSettle();
        expect(find.text(national), findsOneWidget);
      });
    });

    testWidgets(
        'Should cut off the TextField value when limitLength is true and an nsn with format characters longer than the limit for the selected country is provided',
        (tester) async {
      PhoneNumber? phoneNumber = PhoneNumber.parse('+1');

      await tester
          .pumpWidget(getWidget(initialValue: phoneNumber, limitLength: true));
      await tester.pump(const Duration(seconds: 1));
      const national = '212 555 45672';
      const nationalFormatted = '(212) 555-4567';
      const extraNonAllowedNumber = '2';
      final phoneField = find.byType(PhoneFormField);
      await tester.enterText(phoneField, national + extraNonAllowedNumber);
      await tester.pumpAndSettle();
      expect(find.text(nationalFormatted), findsOneWidget);
    });

    group('Directionality', () {
      testWidgets('RTL host without override uses LTR TextField direction',
          (tester) async {
        await tester.pumpWidget(
          getWidget(hostTextDirection: TextDirection.rtl),
        );
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.textDirection, TextDirection.ltr);
      });

      testWidgets('RTL host with LTR override uses LTR TextField direction',
          (tester) async {
        await tester.pumpWidget(
          getWidget(
            hostTextDirection: TextDirection.rtl,
            textDirection: TextDirection.ltr,
          ),
        );
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.textDirection, TextDirection.ltr);
      });

      testWidgets('RTL host with RTL override uses RTL TextField direction',
          (tester) async {
        await tester.pumpWidget(
          getWidget(
            hostTextDirection: TextDirection.rtl,
            textDirection: TextDirection.rtl,
          ),
        );
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.textDirection, TextDirection.rtl);
      });

      testWidgets(
          'RTL host keeps country button slot in suffix path when TextField direction is overridden',
          (tester) async {
        await tester.pumpWidget(
          getWidget(
            hostTextDirection: TextDirection.rtl,
            textDirection: TextDirection.ltr,
          ),
        );
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.decoration?.prefix, isNull);
        expect(textField.decoration?.prefixIcon, isNull);
        expect(textField.decoration?.suffixIcon, isNotNull);

        await tester.pumpWidget(
          getWidget(
            hostTextDirection: TextDirection.rtl,
            textDirection: TextDirection.ltr,
            isCountryButtonPersistent: false,
          ),
        );
        final updatedTextField =
            tester.widget<TextField>(find.byType(TextField));
        expect(updatedTextField.decoration?.prefix, isNull);
        expect(updatedTextField.decoration?.prefixIcon, isNull);
        expect(updatedTextField.decoration?.suffix, isNotNull);
      });

      testWidgets('Country button content remains LTR in RTL context',
          (tester) async {
        await tester.pumpWidget(
          getWidget(hostTextDirection: TextDirection.rtl),
        );
        final directionalityAncestors = find
            .ancestor(
              of: find.byType(CountryButton),
              matching: find.byType(Directionality),
            )
            .evaluate()
            .map((e) => e.widget as Directionality);

        expect(
          directionalityAncestors.any((directionality) =>
              directionality.textDirection == TextDirection.ltr),
          isTrue,
        );
      });

      testWidgets('Country button receives localized semantic label',
          (tester) async {
        await tester.pumpWidget(
          getWidget(hostTextDirection: TextDirection.rtl),
        );

        final formFieldContext = tester.element(find.byType(PhoneFormField));
        final countryLocalization = CountrySelectorLocalization.of(
              formFieldContext,
            ) ??
            CountrySelectorLocalizationEn();
        final expectedLabel = PhoneFieldLocalization.of(formFieldContext)
            .selectACountrySemanticLabel(
          countryLocalization.countryName(IsoCode.US),
          '+${countryLocalization.countryDialCode(IsoCode.US)}',
        );

        final countryButton =
            tester.widget<CountryButton>(find.byType(CountryButton));
        expect(countryButton.semanticLabel, expectedLabel);
      });
    });

    testWidgets('Should forward contextMenuBuilder', (tester) async {
      Widget defaultBuilder(BuildContext context, EditableTextState state) {
        return const SizedBox.shrink();
      }

      await tester.pumpWidget(
        getWidget(
          contextMenuBuilder: defaultBuilder,
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.contextMenuBuilder, isNotNull);
    });

    group('Dispose controller', () {
      testWidgets('Should dispose internal controller', (tester) async {
        await tester.pumpWidget(getWidget());

        var state =
            tester.state<PhoneFormFieldState>(find.byType(PhoneFormField));

        await tester.pumpWidget(Container());

        expect(
            () => state.controller.dispose(),
            throwsA((e) => '$e'.contains(
                'A TextEditingController was used after being disposed')));
      });

      testWidgets('Should not dispose provided controller', (tester) async {
        var controller = PhoneController();
        await tester.pumpWidget(getWidget(controller: controller));
        await tester.pumpWidget(Container());
        controller.dispose();
      });
    });

    group('Dispose focus node', () {
      testWidgets('Should dispose internal focus node', (tester) async {
        await tester.pumpWidget(getWidget());

        var state =
            tester.state<PhoneFormFieldState>(find.byType(PhoneFormField));

        await tester.pumpWidget(Container());

        expect(
            () => state.focusNode.dispose(),
            throwsA((e) =>
                '$e'.contains('A FocusNode was used after being disposed')));
      });

      testWidgets('Should not dispose provided focus node', (tester) async {
        var focusNode = FocusNode();
        await tester.pumpWidget(getWidget(focusNode: focusNode));
        await tester.pumpWidget(Container());
        focusNode.dispose();
      });
    });

    group('readOnly parameter', () {
      testWidgets('Should respect readOnly parameter', (tester) async {
        final controller = PhoneController(
          initialValue: PhoneNumber.parse('+1'),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          getWidget(
            controller: controller,
            enabled: true,
            onChanged: (_) {},
          ),
        );

        final textField = find.byType(TextField);
        expect(
          tester.widget<TextField>(textField).readOnly,
          isFalse,
        );

        await tester.pumpWidget(
          getWidget(
            controller: controller,
            enabled: true,
            onChanged: (_) {},
            readOnly: true,
          ),
        );

        expect(
          tester.widget<TextField>(textField).readOnly,
          isTrue,
        );
      });

      testWidgets('Should not allow text input when readOnly is true',
          (tester) async {
        final controller = PhoneController(
          initialValue: PhoneNumber.parse('+1'),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          getWidget(
            controller: controller,
            enabled: true,
            onChanged: (_) {},
            readOnly: true,
          ),
        );

        final textField = find.byType(TextField);
        await tester.enterText(textField, '12345');

        expect(controller.value.nsn, isEmpty);
      });
    });

    group('canRequestFocus parameter', () {
      testWidgets('Should allow focus when canRequestFocus is true',
          (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          getWidget(
            focusNode: focusNode,
            canRequestFocus: true,
          ),
        );

        final textField = find.byType(TextField);
        expect(
          tester.widget<TextField>(textField).canRequestFocus,
          isTrue,
        );
      });

      testWidgets('Should prevent focus when canRequestFocus is false',
          (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          getWidget(
            focusNode: focusNode,
            canRequestFocus: false,
          ),
        );

        final textField = find.byType(TextField);
        expect(
          tester.widget<TextField>(textField).canRequestFocus,
          isFalse,
        );
      });

      testWidgets(
          'Should not receive focus when canRequestFocus is false and focus is requested',
          (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          getWidget(
            focusNode: focusNode,
            canRequestFocus: false,
          ),
        );

        expect(focusNode.hasFocus, isFalse);

        focusNode.requestFocus();
        await tester.pumpAndSettle();

        expect(focusNode.hasFocus, isFalse);
      });

      testWidgets(
          'Should receive focus when canRequestFocus is true and focus is requested',
          (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          getWidget(
            focusNode: focusNode,
            canRequestFocus: true,
          ),
        );

        expect(focusNode.hasFocus, isFalse);

        focusNode.requestFocus();
        await tester.pumpAndSettle();

        expect(focusNode.hasFocus, isTrue);
      });
    });
  });
}
