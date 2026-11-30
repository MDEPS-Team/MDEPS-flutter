import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/iam/domain/iam_models.dart';

void main() {
  group('EmailPolicy.isValid', () {
    for (final email in [
      'ana@example.pe',
      'Ana.Rivas+ops_2@sub.example.com',
      ' \tana-rivas@example.com\n',
    ]) {
      test(
        'accepts ${email.trim()} with supported punctuation and spacing',
        () {
          final valid = EmailPolicy.isValid(email);

          expect(valid, isTrue);
        },
      );
    }

    for (final (label, email) in [
      ('empty input', ''),
      ('whitespace only', ' \t\n'),
      ('missing at sign', 'ana.example.com'),
      ('missing local part', '@example.com'),
      ('missing top-level domain', 'ana@example'),
      ('one-letter top-level domain', 'ana@example.c'),
      ('numeric top-level domain', 'ana@example.123'),
      ('multiple at signs', 'ana@@example.com'),
      ('internal space', 'ana rivas@example.com'),
      ('unsupported local-part punctuation', 'ana!rivas@example.com'),
    ]) {
      test('rejects $label', () {
        final valid = EmailPolicy.isValid(email);

        expect(valid, isFalse);
      });
    }
  });

  group('PasswordPolicy', () {
    for (final (label, password, strength, isAcceptable) in [
      ('empty input', '', PasswordStrength.none, false),
      (
        'seven characters with mixed classes',
        'Ab1!xyz',
        PasswordStrength.weak,
        false,
      ),
      ('eight lowercase letters', 'abcdefgh', PasswordStrength.weak, false),
      (
        'eight characters with mixed case and digits',
        'Abcdefg1',
        PasswordStrength.medium,
        true,
      ),
      (
        'eleven characters with mixed case and digits',
        'Abcdefghij1',
        PasswordStrength.medium,
        true,
      ),
      (
        'twelve characters with mixed case and digits',
        'Abcdefghijk1',
        PasswordStrength.strong,
        true,
      ),
      ('a special character', 'Abcdef1!', PasswordStrength.strong, true),
      ('an internal space', 'Abcde 1f', PasswordStrength.strong, true),
      ('whitespace only', '        ', PasswordStrength.weak, false),
    ]) {
      test('classifies $label and enforces the policy', () {
        final actualStrength = PasswordPolicy.strength(password);
        final accepted = PasswordPolicy.isAcceptable(password);

        expect(actualStrength, strength);
        expect(accepted, isAcceptable);
      });
    }
  });
}
