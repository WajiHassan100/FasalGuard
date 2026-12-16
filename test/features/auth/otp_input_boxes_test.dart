import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fasalguard/features/auth/presentation/widgets/otp_input_boxes.dart';

void main() {
  group('OtpInputBoxes', () {
    testWidgets('typing 6 digits completes OTP', (WidgetTester tester) async {
      String? completedCode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpInputBoxes(
              onCompleted: (code) => completedCode = code,
            ),
          ),
        ),
      );

      for (var i = 0; i < 6; i++) {
        await tester.enterText(
          find.byKey(ValueKey('otp_box_$i')),
          '${i + 1}',
        );
        await tester.pump();
      }

      expect(completedCode, '123456');
    });

    testWidgets('backspace clears previous box when current box is empty', (
      WidgetTester tester,
    ) async {
      String latestCode = '';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpInputBoxes(
              onCompleted: (_) {},
              onChanged: (code) => latestCode = code,
            ),
          ),
        ),
      );

      await tester.enterText(find.byKey(const ValueKey('otp_box_0')), '1');
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('otp_box_1')), '2');
      await tester.pump();
      expect(latestCode, '12');

      // Focus moves automatically to box 2 (currently empty); pressing backspace clears box 1.
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(latestCode, '1');
    });

    testWidgets('pasting 6 digits fills all boxes and completes OTP', (
      WidgetTester tester,
    ) async {
      String? completedCode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpInputBoxes(
              onCompleted: (code) => completedCode = code,
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey('otp_box_0')),
        '123456',
      );
      await tester.pump();

      expect(completedCode, '123456');
      for (var i = 0; i < 6; i++) {
        final field = tester.widget<TextField>(
          find.byKey(ValueKey('otp_box_$i')),
        );
        expect(field.controller?.text, '${i + 1}');
      }
    });
  });
}
