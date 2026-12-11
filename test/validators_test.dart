import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/validators.dart';

void main() {
  group('validateName', () {
    test('rejects null', () {
      expect(validateName(null), 'Please enter your name');
    });

    test('rejects an empty or blank name', () {
      expect(validateName(''), 'Please enter your name');
      expect(validateName('   '), 'Please enter your name');
    });

    test('rejects a name with fewer than 3 characters', () {
      expect(validateName('Al'), 'Name must have at least 3 characters');
    });

    test('accepts a name with 3 or more characters', () {
      expect(validateName('Ali'), isNull);
      expect(validateName('  Siti Aminah  '), isNull);
    });
  });

  group('validateEmail', () {
    test('rejects an empty email', () {
      expect(validateEmail(''), 'Please enter your email');
      expect(validateEmail(null), 'Please enter your email');
    });

    test('rejects an email without a domain', () {
      expect(validateEmail('ali@'), 'Enter a valid email address');
      expect(validateEmail('ali.mail.com'), 'Enter a valid email address');
    });

    test('accepts a valid email', () {
      expect(validateEmail('ali@mail.com'), isNull);
    });
  });

  group('validatePhone', () {
    test('rejects an empty phone number', () {
      expect(validatePhone(''), 'Please enter your phone number');
      expect(validatePhone(null), 'Please enter your phone number');
    });

    test('rejects fewer than 10 digits', () {
      expect(validatePhone('012345678'), 'Use 10 or 11 digits, numbers only');
    });

    test('rejects letters and more than 11 digits', () {
      expect(validatePhone('01234abcde'), 'Use 10 or 11 digits, numbers only');
      expect(
        validatePhone('012345678901'),
        'Use 10 or 11 digits, numbers only',
      );
    });

    test('accepts 10 or 11 digits', () {
      expect(validatePhone('0123456789'), isNull);
      expect(validatePhone('01234567890'), isNull);
    });
  });

  group('validateCheckIn', () {
    test('rejects a missing date', () {
      expect(validateCheckIn(null), 'Choose a check-in date');
    });

    test('accepts a chosen date', () {
      expect(validateCheckIn(DateTime(2026, 11, 20)), isNull);
    });
  });

  group('validateAgreement', () {
    test('rejects an unticked policy box', () {
      expect(validateAgreement(false), 'Please accept the hotel policy');
    });

    test('accepts a ticked policy box', () {
      expect(validateAgreement(true), isNull);
    });
  });

  group('validatePassword', () {
    test('rejects an empty password', () {
      expect(validatePassword(''), 'Please enter a password');
      expect(validatePassword(null), 'Please enter a password');
    });

    test('rejects fewer than 6 characters', () {
      expect(
        validatePassword('abc12'),
        'Password must have at least 6 characters',
      );
    });

    test('accepts 6 or more characters', () {
      expect(validatePassword('secret1'), isNull);
    });
  });

  group('validateConfirmPassword', () {
    test('rejects an empty confirmation', () {
      expect(
        validateConfirmPassword('', 'secret1'),
        'Please confirm your password',
      );
    });

    test('rejects a different password', () {
      expect(
        validateConfirmPassword('secret2', 'secret1'),
        'Passwords do not match',
      );
    });

    test('accepts the same password', () {
      expect(validateConfirmPassword('secret1', 'secret1'), isNull);
    });
  });
}
