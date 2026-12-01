import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/core/theme/vx_colors.dart';
import 'package:mdeps_flutter/iam/ui/screens/terms_screen.dart';

void main() {
  testWidgets('Shows the terms and privacy policy', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TermsScreen()));

    expect(find.text('Terms of Service and Privacy Policy'), findsOneWidget);
    expect(find.text('Article 1. Purpose'), findsOneWidget);
  });

  for (final (button, expected) in [('I accept the Terms', true), ('I do not accept', false)]) {
    testWidgets('The sign-up modal returns $expected for "$button"', (tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await askTermsAcceptance(context),
              child: const Text('open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Article 1. Purpose'), findsOneWidget);

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(result, expected);
      expect(find.byType(TermsAcceptanceDialog), findsNothing);
    });
  }
}
