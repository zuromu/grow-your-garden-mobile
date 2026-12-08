import 'package:flutter_test/flutter_test.dart';
import 'package:grow_your_garden_mobile/utils/auth_validators.dart';

void main() {
  group('login', () {
    test('needs a username and a password', () {
      expect(AuthValidators.loginUsername(''), 'Please enter your username.');
      expect(AuthValidators.loginUsername('   '), 'Please enter your username.');
      expect(AuthValidators.loginUsername('bengrows'), isNull);
      expect(AuthValidators.loginPassword(''), 'Please enter your password.');
      expect(AuthValidators.loginPassword('x'), isNull);
    });
  });

  group('register', () {
    test('username', () {
      expect(AuthValidators.username(''), 'Please enter a username.');
      expect(AuthValidators.username('ben grows'), contains('letters, numbers'));
      expect(AuthValidators.username('a' * 151), contains('150'));
      expect(AuthValidators.username('ben_grows.1'), isNull);
    });

    test('email', () {
      expect(AuthValidators.email(''), 'Please enter your email.');
      expect(AuthValidators.email('ben@mail'), 'Please enter a valid email address.');
      expect(AuthValidators.email('ben@mail.com'), isNull);
    });

    test('password', () {
      expect(AuthValidators.password(''), 'Please enter a password.');
      expect(AuthValidators.password('short'), contains('at least 8 characters'));
      expect(AuthValidators.password('12345678'), 'This password is only numbers.');
      expect(
        AuthValidators.password('bengrows99', username: 'bengrows'),
        'This password is too close to your username.',
      );
      expect(AuthValidators.password('tomatoes123', username: 'ben'), isNull);
    });

    test('confirm password and the kind neighbor box', () {
      expect(AuthValidators.confirmPassword('', 'tomatoes123'), 'Please type your password again.');
      expect(AuthValidators.confirmPassword('tomatoes124', 'tomatoes123'), "The two passwords don't match.");
      expect(AuthValidators.confirmPassword('tomatoes123', 'tomatoes123'), isNull);
      expect(AuthValidators.agreed(false), 'Please agree to be a kind neighbor to join.');
      expect(AuthValidators.agreed(true), isNull);
    });
  });
}
