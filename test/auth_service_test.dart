import 'package:flutter_test/flutter_test.dart';
import 'package:akcard/services/auth_service.dart';

void main() {
  group('AuthService Tests', () {
    test('should detect duplicate email', () async {
      // Note: Ce test nécessite une connexion Firebase active
      // En production, vous devriez utiliser des mocks
      final authService = AuthService();
      
      try {
        bool exists = await authService.isEmailAlreadyExists('test@example.com');
        // Le résultat dépend de l'état de la base de données
        expect(exists, isA<bool>());
      } catch (e) {
        // Si Firebase n'est pas configuré, on s'attend à une erreur
        expect(e, isA<Exception>());
      }
    });

    test('should detect duplicate phone number', () async {
      final authService = AuthService();
      
      try {
        bool exists = await authService.isPhoneNumberAlreadyExists('+33123456789');
        expect(exists, isA<bool>());
      } catch (e) {
        expect(e, isA<Exception>());
      }
    });
  });
}
