import 'package:flutter_test/flutter_test.dart';
import 'package:ts_learning/features/auth/presentation/auth_form_validators.dart';

void main() {
  group('AuthFormValidators', () {
    test('requires a non-empty name within the supported length', () {
      expect(AuthFormValidators.name('   '), isNotNull);
      expect(AuthFormValidators.name('A Student'), isNull);
      expect(AuthFormValidators.name('a' * 101), isNotNull);
    });

    test('accepts a valid email and rejects malformed addresses', () {
      expect(AuthFormValidators.email('student@example.com'), isNull);
      expect(AuthFormValidators.email('not-an-email'), isNotNull);
    });

    test('requires passwords to contain at least eight characters', () {
      expect(AuthFormValidators.password('short'), isNotNull);
      expect(AuthFormValidators.password('long-enough'), isNull);
    });
  });
}
