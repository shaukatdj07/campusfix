import 'package:campusfix/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('email', () {
    test('rejects empty and malformed addresses', () {
      expect(Validators.email(null), isNotNull);
      expect(Validators.email('  '), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
    });

    test('accepts a normal address', () {
      expect(Validators.email('ali@test.edu'), isNull);
    });
  });

  group('universityEmail', () {
    test('accepts the allowed domain in any letter case', () {
      expect(Validators.universityEmail('ali@test.edu'), isNull);
      expect(Validators.universityEmail('ALI@TEST.EDU'), isNull);
    });

    test('rejects another domain and names the allowed one', () {
      final message = Validators.universityEmail('ali@gmail.com');
      expect(message, isNotNull);
      expect(message, contains('@test.edu'));
    });
  });

  group('password', () {
    test('needs at least 8 characters', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('short'), isNotNull);
      expect(Validators.password('12345678'), isNull);
    });

    test('confirmation must match', () {
      expect(Validators.confirmPassword('abc', 'abcdefgh'), isNotNull);
      expect(Validators.confirmPassword('abcdefgh', 'abcdefgh'), isNull);
    });
  });

  group('registration number', () {
    test('accepts letters, digits, dashes and slashes', () {
      expect(Validators.registrationNumber('2021-CS-001'), isNull);
      expect(Validators.registrationNumber('BSSE/21/07'), isNull);
    });

    test('rejects too short or unusual characters', () {
      expect(Validators.registrationNumber('ab'), isNotNull);
      expect(Validators.registrationNumber('2021 CS'), isNotNull);
    });
  });

  group('complaint fields', () {
    test('title needs 5 to 100 characters', () {
      expect(Validators.complaintTitle('abc'), isNotNull);
      expect(Validators.complaintTitle('Broken fan'), isNull);
      expect(Validators.complaintTitle('x' * 101), isNotNull);
    });

    test('room number is required', () {
      expect(Validators.roomNumber(''), isNotNull);
      expect(Validators.roomNumber('12B'), isNull);
    });

    test('description is optional but limited', () {
      expect(Validators.complaintDescription(''), isNull);
      expect(Validators.complaintDescription('x' * 501), isNotNull);
    });

    test('category name needs 2 to 40 characters', () {
      expect(Validators.categoryName('A'), isNotNull);
      expect(Validators.categoryName('Labs'), isNull);
    });
  });
}
