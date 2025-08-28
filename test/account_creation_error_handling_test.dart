import 'package:flutter_test/flutter_test.dart';
import 'package:akcard/services/gemini_service.dart';

void main() {
  group('Gestion d\'erreur lors de la création de compte', () {
    
    test('getUserMessage gère l\'erreur VISAGE_MULTIPLE_OR_MISSING', () {
      final result = {
        'success': false,
        'error': 'VISAGE_MULTIPLE_OR_MISSING',
        'message': 'Un seul visage est requis pour la vérification d\'identité. Veuillez prendre une photo claire avec un seul visage visible.',
      };
      
      final message = GeminiService.getUserMessage(result);
      expect(message, contains('Un seul visage est requis'));
      expect(message, contains('seul visage visible'));
    });
    
    test('getUserMessage gère l\'erreur VISAGE_NOT_CLEAR', () {
      final result = {
        'success': false,
        'error': 'VISAGE_NOT_CLEAR',
        'message': 'Visages non clairement visibles. Veuillez prendre une photo plus claire.',
      };
      
      final message = GeminiService.getUserMessage(result);
      expect(message, contains('Visages non clairement visibles'));
      expect(message, contains('photo plus claire'));
    });
    
    test('getUserMessage gère l\'erreur API_ERROR', () {
      final result = {
        'success': false,
        'error': 'API_ERROR',
        'message': 'Erreur lors de la vérification. Veuillez réessayer.',
      };
      
      final message = GeminiService.getUserMessage(result);
      expect(message, contains('Erreur lors de la vérification'));
      expect(message, contains('réessayer'));
    });
    
    test('getUserMessage utilise le message personnalisé si disponible', () {
      final result = {
        'success': false,
        'error': 'CUSTOM_ERROR',
        'message': 'Message personnalisé pour l\'utilisateur',
      };
      
      final message = GeminiService.getUserMessage(result);
      expect(message, equals('Message personnalisé pour l\'utilisateur'));
    });
    
    test('getUserMessage gère les succès correctement', () {
      final verifiedResult = {
        'success': true,
        'similarity_score': 85,
        'is_same_person': true,
        'confidence': 'high',
      };
      
      final message = GeminiService.getUserMessage(verifiedResult);
      expect(message, equals('✅ Identité vérifiée avec succès !'));
    });
    
    test('getUserMessage gère les échecs avec taux de ressemblance', () {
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
    
    test('getProcessingMessage retourne le bon message', () {
      final message = GeminiService.getProcessingMessage();
      expect(message, equals('🔄 Traitement en cours...'));
    });
    
    test('isIdentityValid fonctionne avec les nouveaux formats', () {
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
        'success': false,
        'error': 'VISAGE_MULTIPLE_OR_MISSING',
        'message': 'Un seul visage est requis',
      };
      
      expect(GeminiService.isIdentityValid(invalidResult), isFalse);
    });
    
    test('isIdentityValid gère les cas d\'erreur', () {
      // Test avec une erreur de visage
      final faceErrorResult = {
        'success': false,
        'error': 'VISAGE_MULTIPLE_OR_MISSING',
        'message': 'Un seul visage est requis',
      };
      
      expect(GeminiService.isIdentityValid(faceErrorResult), isFalse);
      
      // Test avec une erreur API
      final apiErrorResult = {
        'success': false,
        'error': 'API_ERROR',
        'message': 'Erreur lors de la vérification',
      };
      
      expect(GeminiService.isIdentityValid(apiErrorResult), isFalse);
    });
  });
}
