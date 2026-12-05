import 'package:flutter_test/flutter_test.dart';
import 'package:atomicos_mobile/modules/auth/requests/signin.request.dart';

void main() {
  group('SignInRequest', () {
    test('toJson() maps fields correctly', () {
      final request = SignInRequest(
        signinKey: 'test@example.com',
        password: 'password123',
      );

      final json = request.toJson();

      expect(json, equals({
        'user': {
          'signin_key': 'test@example.com',
          'password': 'password123',
        }
      }));
    });
  });
}
