import 'package:flutter_test/flutter_test.dart';

import 'package:dine_go/utils/validators.dart';

void main() {
  group('Full Name Validation', () {
    test('Reject empty full name', () {
      expect(
        Validators.validateFullName(''),
        isNotNull,
      );
    });

    test('Reject a name containing only spaces', () {
      expect(
        Validators.validateFullName('   '),
        isNotNull,
      );
    });

    test('Reject a single character name', () {
      expect(
        Validators.validateFullName('A'),
        isNotNull,
      );
    });

    test('Reject a name exceeding 50 characters', () {
      expect(
        Validators.validateFullName('A' * 51),
        isNotNull,
      );
    });

    test('Accept a valid full name', () {
      expect(
        Validators.validateFullName('Sample User'),
        isNull,
      );
    });
  });

  group('Email Validation', () {
    test('Reject empty email address', () {
      expect(
        Validators.validateEmail(''),
        isNotNull,
      );
    });

    test('Reject invalid email address', () {
      expect(
        Validators.validateEmail('invalidemail'),
        isNotNull,
      );
    });

    test('Accept valid email address', () {
      expect(
        Validators.validateEmail('user@example.com'),
        isNull,
      );
    });

    test('Accept email with surrounding spaces', () {
      expect(
        Validators.validateEmail(' user@example.com '),
        isNull,
      );
    });
  });

  group('Registration Password Validation', () {
    test('Reject empty password', () {
      expect(
        Validators.validatePassword(''),
        isNotNull,
      );
    });

    test('Reject a password containing only spaces', () {
      expect(
        Validators.validatePassword('      '),
        isNotNull,
      );
    });

    test('Reject password shorter than 6 characters', () {
      expect(
        Validators.validatePassword('12345'),
        isNotNull,
      );
    });

    test('Accept valid password', () {
      expect(
        Validators.validatePassword('DineGo123'),
        isNull,
      );
    });

    test('Accept minimum password length', () {
      expect(
        Validators.validatePassword('Abc123'),
        isNull,
      );
    });
  });

  group('Login Password Validation', () {
    test('Reject empty login password', () {
      expect(
        Validators.validateLoginPassword(''),
        isNotNull,
      );
    });

    test('Accept non-empty login password', () {
      expect(
        Validators.validateLoginPassword('DineGo123'),
        isNull,
      );
    });
  });

  group('Confirm Password Validation', () {
    test('Reject empty password confirmation', () {
      expect(
        Validators.validateConfirmPassword(
          '',
          'DineGo123',
        ),
        isNotNull,
      );
    });

    test('Reject different passwords', () {
      expect(
        Validators.validateConfirmPassword(
          'DineGo456',
          'DineGo123',
        ),
        isNotNull,
      );
    });

    test('Accept matching passwords', () {
      expect(
        Validators.validateConfirmPassword(
          'DineGo123',
          'DineGo123',
        ),
        isNull,
      );
    });
  });
}