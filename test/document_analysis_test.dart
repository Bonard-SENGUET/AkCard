import 'package:flutter_test/flutter_test.dart';
import 'package:akcard/services/gemini_service.dart';

void main() {
  group('Test d\'analyse de document d\'identité', () {
    
    test('isIdentityDocumentValid fonctionne avec des données valides', () {
      final validResult = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
        },
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      expect(GeminiService.isIdentityDocumentValid(validResult), isTrue);
    });
    
    test('isIdentityDocumentValid rejette les documents sans visage', () {
      final noFaceResult = {
        'success': true,
        'hasFace': false,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
        },
      };
      
      expect(GeminiService.isIdentityDocumentValid(noFaceResult), isFalse);
    });
    
    test('isIdentityDocumentValid rejette les documents avec données manquantes', () {
      final incompleteResult = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': '', // Prénoms manquants
          'dateOfBirth': '15/03/1990',
        },
      };
      
      expect(GeminiService.isIdentityDocumentValid(incompleteResult), isFalse);
    });
    
    test('getDocumentAnalysisMessage gère les succès correctement', () {
      final successResult = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
        },
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      final message = GeminiService.getDocumentAnalysisMessage(successResult);
      
      expect(message, contains('✅ Document d\'identité analysé avec succès'));
      expect(message, contains('Nom : MVOGO'));
      expect(message, contains('Prénoms : Jean Pierre'));
      expect(message, contains('Date de naissance : 15/03/1990'));
      expect(message, contains('Visage excellent'));
      expect(message, contains('Image excellent'));
    });
    
    test('getDocumentAnalysisMessage gère l\'erreur NO_FACE_OR_UNREADABLE', () {
      final errorResult = {
        'success': false,
        'error': 'NO_FACE_OR_UNREADABLE',
        'message': 'Aucun visage visible ou informations illisibles sur la carte d\'identité',
        'hasFace': false,
        'extractedData': null,
        'imageQuality': 'poor',
        'confidence': 'none',
      };
      
      final message = GeminiService.getDocumentAnalysisMessage(errorResult);
      
      expect(message, contains('❌ Aucun visage visible'));
      expect(message, contains('photo plus claire'));
    });
    
    test('getDocumentAnalysisMessage gère l\'erreur ANALYSIS_ERROR', () {
      final errorResult = {
        'success': false,
        'error': 'ANALYSIS_ERROR',
        'message': 'Erreur lors de l\'analyse du document',
        'hasFace': false,
        'extractedData': null,
        'imageQuality': 'unknown',
        'confidence': 'none',
      };
      
      final message = GeminiService.getDocumentAnalysisMessage(errorResult);
      
      expect(message, contains('❌ Erreur lors de l\'analyse du document'));
    });
    
    test('getDocumentAnalysisMessage utilise le message personnalisé si disponible', () {
      final customErrorResult = {
        'success': false,
        'error': 'CUSTOM_ERROR',
        'message': 'Message personnalisé pour l\'utilisateur',
        'hasFace': false,
        'extractedData': null,
      };
      
      final message = GeminiService.getDocumentAnalysisMessage(customErrorResult);
      
      expect(message, equals('Message personnalisé pour l\'utilisateur'));
    });
    
    test('getDocumentAnalysisMessage gère les cas d\'erreur inconnus', () {
      final unknownErrorResult = {
        'success': false,
        'error': 'UNKNOWN_ERROR',
        'hasFace': false,
        'extractedData': null,
      };
      
      final message = GeminiService.getDocumentAnalysisMessage(unknownErrorResult);
      
      expect(message, contains('❌ Erreur lors de l\'analyse du document d\'identité'));
    });
  });
}
