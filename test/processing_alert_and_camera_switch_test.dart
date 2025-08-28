import 'package:flutter_test/flutter_test.dart';
import 'package:akcard/services/gemini_service.dart';

void main() {
  group('Alerte de traitement et confirmation de changement de caméra', () {
    
    test('getProcessingMessage retourne le bon message', () {
      final message = GeminiService.getProcessingMessage();
      expect(message, equals('🔄 Traitement en cours...'));
    });
    
    test('getUserMessage simplifie le message de succès', () {
      final verifiedResult = {
        'success': true,
        'similarity_score': 85,
        'is_same_person': true,
        'confidence': 'high',
      };
      
      final message = GeminiService.getUserMessage(verifiedResult);
      expect(message, equals('✅ Identité vérifiée avec succès !'));
      expect(message, isNot(contains('85%')));
    });
    
    test('getUserMessage garde le taux de ressemblance pour les échecs', () {
      final failedResult = {
        'success': true,
        'similarity_score': 45,
        'is_same_person': false,
        'confidence': 'low',
      };
      
      final message = GeminiService.getUserMessage(failedResult);
      expect(message, contains('45%'));
      expect(message, contains('Identité non vérifiée'));
    });
    
    test('getUserMessage gère les erreurs de vérification', () {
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
