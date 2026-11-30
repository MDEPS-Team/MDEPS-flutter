import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/core/theme/vx_colors.dart';
import 'package:mdeps_flutter/iam/ui/screens/terms_screen.dart';

void main() {
  testWidgets('Shows the terms and privacy policy', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TermsScreen()));

    expect(find.text('Terms of Service and Privacy Policy'), findsOneWidget);
    expect(find.text('1. Purpose'), findsOneWidget);
  });
}
