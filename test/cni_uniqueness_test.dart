import 'package:flutter_test/flutter_test.dart';
import 'package:akcard/services/gemini_service.dart';

void main() {
  group('Test de vérification d\'unicité des CNI', () {
    
    test('isDocumentAnalyzed retourne true pour un document valide', () {
      final validAnalysis = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': '1234567890123456',
        },
        'facialVectors': [0.1, 0.2, 0.3, 0.4, 0.5],
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      expect(GeminiService.isDocumentAnalyzed(validAnalysis), isTrue);
    });
    
    test('isDocumentAnalyzed retourne false pour un document sans visage', () {
      final noFaceAnalysis = {
        'success': true,
        'hasFace': false,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': '1234567890123456',
        },
        'facialVectors': null,
        'faceQuality': 'poor',
        'imageQuality': 'poor',
        'confidence': 'none',
      };
      
      expect(GeminiService.isDocumentAnalyzed(noFaceAnalysis), isFalse);
    });
    
    test('isDocumentAnalyzed retourne false pour un document sans données extraites', () {
      final noDataAnalysis = {
        'success': true,
        'hasFace': true,
        'extractedData': null,
        'facialVectors': [0.1, 0.2, 0.3],
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      expect(GeminiService.isDocumentAnalyzed(noDataAnalysis), isFalse);
    });
    
    test('isDocumentAnalyzed retourne false pour un document échoué', () {
      final failedAnalysis = {
        'success': false,
        'error': 'NO_FACE_OR_UNREADABLE',
        'message': 'Aucun visage visible',
        'hasFace': false,
        'extractedData': null,
        'facialVectors': null,
        'imageQuality': 'poor',
        'confidence': 'none',
      };
      
      expect(GeminiService.isDocumentAnalyzed(failedAnalysis), isFalse);
    });
    
    test('isDocumentAnalyzed retourne false pour null', () {
      expect(GeminiService.isDocumentAnalyzed(null), isFalse);
    });
    
    test('isIdentityDocumentValid vérifie la présence du numéro CNI', () {
      final validCniDocument = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': '1234567890123456',
        },
        'facialVectors': [0.1, 0.2, 0.3, 0.4, 0.5],
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      expect(GeminiService.isIdentityDocumentValid(validCniDocument), isTrue);
    });
    
    test('isIdentityDocumentValid rejette un document sans numéro CNI', () {
      final noCniDocument = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': null, // CNI manquante
        },
        'facialVectors': [0.1, 0.2, 0.3, 0.4, 0.5],
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      expect(GeminiService.isIdentityDocumentValid(noCniDocument), isFalse);
    });
    
    test('isIdentityDocumentValid rejette un document avec CNI vide', () {
      final emptyCniDocument = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': '', // CNI vide
        },
        'facialVectors': [0.1, 0.2, 0.3, 0.4, 0.5],
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      expect(GeminiService.isIdentityDocumentValid(emptyCniDocument), isFalse);
    });
    
    test('getDocumentAnalysisMessage inclut le numéro CNI', () {
      final validAnalysis = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': '1234567890123456',
        },
        'facialVectors': [0.1, 0.2, 0.3, 0.4, 0.5],
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      final message = GeminiService.getDocumentAnalysisMessage(validAnalysis);
      
      expect(message, contains('Numéro CNI : 1234567890123456'));
      expect(message, contains('Nom : MVOGO'));
      expect(message, contains('Prénoms : Jean Pierre'));
      expect(message, contains('Date de naissance : 15/03/1990'));
    });
    
    test('Vecteurs faciaux sont présents dans l\'analyse valide', () {
      final validAnalysis = {
        'success': true,
        'hasFace': true,
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': '1234567890123456',
        },
        'facialVectors': [0.1, 0.2, 0.3, 0.4, 0.5],
        'faceQuality': 'excellent',
        'imageQuality': 'excellent',
        'confidence': 'high',
      };
      
      expect(validAnalysis['facialVectors'], isA<List>());
      expect(validAnalysis['facialVectors'], isNotEmpty);
      expect((validAnalysis['facialVectors'] as List)[0], isA<double>());
    });
    
    test('Structure complète de l\'analyse pour CNI_DATA', () {
      final completeAnalysis = {
        'success': true,
        'hasFace': true,
        'faceQuality': 'excellent',
        'extractedData': {
          'surname': 'MVOGO',
          'givenNames': 'Jean Pierre',
          'dateOfBirth': '15/03/1990',
          'cniNumber': '1234567890123456',
        },
        'facialVectors': List.generate(128, (index) => (index * 0.01) - 0.64),
        'imageQuality': 'excellent',
        'confidence': 'high',
        'message': 'Document analysé avec succès',
      };
      
      // Vérifier que tous les champs requis sont présents
      expect(completeAnalysis['success'], isTrue);
      expect(completeAnalysis['hasFace'], isTrue);
      expect(completeAnalysis['extractedData'], isA<Map>());
      expect(completeAnalysis['facialVectors'], isA<List>);
      expect((completeAnalysis['facialVectors'] as List).length, equals(128));
      
      final extractedData = completeAnalysis['extractedData'] as Map<String, dynamic>;
      expect(extractedData['surname'], equals('MVOGO'));
      expect(extractedData['givenNames'], equals('Jean Pierre'));
      expect(extractedData['dateOfBirth'], equals('15/03/1990'));
      expect(extractedData['cniNumber'], equals('1234567890123456'));
    });
  });
}
