import 'package:flutter_test/flutter_test.dart';
import 'package:akcard/services/gemini_service.dart';

void main() {
  group('Améliorations de la vérification des visages', () {
    
    test('getUserMessage simplifie le message quand l\'identité est vérifiée', () {
      // Test avec une identité vérifiée
      final verifiedResult = {
        'success': true,
        'similarity_score': 85,
        'is_same_person': true,
        'confidence': 'high',
      };
      
      final message = GeminiService.getUserMessage(verifiedResult);
      
      // Le message ne doit plus contenir le taux de ressemblance
      expect(message, equals('✅ Identité vérifiée avec succès !'));
      expect(message, isNot(contains('85%')));
    });
    
    test('getUserMessage garde le taux de ressemblance pour les échecs', () {
      // Test avec une identité non vérifiée
      final failedResult = {
        'success': true,
        'similarity_score': 45,
        'is_same_person': false,
        'confidence': 'low',
      };
      
      final message = GeminiService.getUserMessage(failedResult);
      
      // Le message doit contenir le taux de ressemblance pour les échecs
      expect(message, contains('45%'));
      expect(message, contains('Identité non vérifiée'));
    });
    
    test('getUserMessage gère les erreurs de vérification', () {
      // Test avec une erreur
      final errorResult = {
        'success': false,
        'error': 'Erreur API',
      };
      
      final message = GeminiService.getUserMessage(errorResult);
      
      expect(message, equals('Erreur lors de la vérification. Veuillez réessayer.'));
    });
    
    test('isIdentityValid fonctionne correctement', () {
      // Test avec une identité valide
      final validResult = {
        'success': true,
        'similarity_score': 80,
        'is_same_person': true,
        'confidence': 'high',
      };
      
      expect(GeminiService.isIdentityValid(validResult), isTrue);
      
      // Test avec une identité invalide
      final invalidResult = {
        'success': true,
        'similarity_score': 60,
        'is_same_person': false,
        'confidence': 'low',
      };
      
      expect(GeminiService.isIdentityValid(invalidResult), isFalse);
    });
  });
}
