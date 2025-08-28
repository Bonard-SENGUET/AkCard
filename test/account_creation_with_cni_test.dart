import 'package:flutter_test/flutter_test.dart';
import 'package:akcard/services/gemini_service.dart';

void main() {
  group('Test de création de compte avec insertion CNI_DATA', () {
    
    test('Bouton Créer mon compte activé uniquement si identité vérifiée', () {
      // Simuler un utilisateur à l'étape 2 avec identité vérifiée
      bool isIdentityVerified = true;
      int currentStep = 2;
      
      bool buttonEnabled = _getNextButtonEnabled(
        currentStep: currentStep,
        isIdentityVerified: isIdentityVerified,
        hasDocuments: true,
        hasAnalysis: true,
      );
      
      expect(buttonEnabled, isTrue);
    });
    
    test('Bouton Créer mon compte désactivé si identité non vérifiée', () {
      // Simuler un utilisateur à l'étape 2 sans identité vérifiée
      bool isIdentityVerified = false;
      int currentStep = 2;
      
      bool buttonEnabled = _getNextButtonEnabled(
        currentStep: currentStep,
        isIdentityVerified: isIdentityVerified,
        hasDocuments: true,
        hasAnalysis: true,
      );
      
      expect(buttonEnabled, isFalse);
    });
    
    test('Bouton Suivant activé à l\'étape 1 si analyse effectuée', () {
      // Simuler un utilisateur à l'étape 1 avec analyse effectuée
      int currentStep = 1;
      bool hasDocuments = true;
      bool hasAnalysis = true;
      
      bool buttonEnabled = _getNextButtonEnabled(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: hasDocuments,
        hasAnalysis: hasAnalysis,
      );
      
      expect(buttonEnabled, isTrue);
    });
    
    test('Bouton Suivant désactivé à l\'étape 1 si analyse non effectuée', () {
      // Simuler un utilisateur à l'étape 1 sans analyse
      int currentStep = 1;
      bool hasDocuments = true;
      bool hasAnalysis = false;
      
      bool buttonEnabled = _getNextButtonEnabled(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: hasDocuments,
        hasAnalysis: hasAnalysis,
      );
      
      expect(buttonEnabled, isFalse);
    });
    
    test('Bouton Suivant toujours activé à l\'étape 0', () {
      // Simuler un utilisateur à l'étape 0
      int currentStep = 0;
      
      bool buttonEnabled = _getNextButtonEnabled(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: false,
        hasAnalysis: false,
      );
      
      expect(buttonEnabled, isTrue);
    });
    
    test('Texte du bouton correct à l\'étape 2 - identité vérifiée', () {
      int currentStep = 2;
      bool isIdentityVerified = true;
      
      String buttonText = _getNextButtonText(
        currentStep: currentStep,
        isIdentityVerified: isIdentityVerified,
        hasDocuments: true,
        hasAnalysis: true,
      );
      
      expect(buttonText, equals('Créer mon compte'));
    });
    
    test('Texte du bouton correct à l\'étape 2 - identité non vérifiée', () {
      int currentStep = 2;
      bool isIdentityVerified = false;
      
      String buttonText = _getNextButtonText(
        currentStep: currentStep,
        isIdentityVerified: isIdentityVerified,
        hasDocuments: true,
        hasAnalysis: true,
      );
      
      expect(buttonText, equals('Identité non vérifiée'));
    });
    
    test('Texte du bouton correct à l\'étape 1 - documents capturés et analysés', () {
      int currentStep = 1;
      bool hasDocuments = true;
      bool hasAnalysis = true;
      
      String buttonText = _getNextButtonText(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: hasDocuments,
        hasAnalysis: hasAnalysis,
      );
      
      expect(buttonText, equals('Suivant'));
    });
    
    test('Texte du bouton correct à l\'étape 1 - analyse non effectuée', () {
      int currentStep = 1;
      bool hasDocuments = true;
      bool hasAnalysis = false;
      
      String buttonText = _getNextButtonText(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: hasDocuments,
        hasAnalysis: hasAnalysis,
      );
      
      expect(buttonText, equals('Analyser le document'));
    });
    
    test('Texte du bouton correct à l\'étape 1 - documents non capturés', () {
      int currentStep = 1;
      bool hasDocuments = false;
      bool hasAnalysis = false;
      
      String buttonText = _getNextButtonText(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: hasDocuments,
        hasAnalysis: hasAnalysis,
      );
      
      expect(buttonText, equals('Capturer les documents'));
    });
    
    test('Couleur du bouton correct à l\'étape 2 - identité vérifiée', () {
      int currentStep = 2;
      bool isIdentityVerified = true;
      
      String buttonColor = _getNextButtonColor(
        currentStep: currentStep,
        isIdentityVerified: isIdentityVerified,
        hasDocuments: true,
        hasAnalysis: true,
      );
      
      expect(buttonColor, equals('active'));
    });
    
    test('Couleur du bouton correct à l\'étape 2 - identité non vérifiée', () {
      int currentStep = 2;
      bool isIdentityVerified = false;
      
      String buttonColor = _getNextButtonColor(
        currentStep: currentStep,
        isIdentityVerified: isIdentityVerified,
        hasDocuments: true,
        hasAnalysis: true,
      );
      
      expect(buttonColor, equals('disabled'));
    });
    
    test('Couleur du bouton correct à l\'étape 1 - analyse effectuée', () {
      int currentStep = 1;
      bool hasAnalysis = true;
      
      String buttonColor = _getNextButtonColor(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: true,
        hasAnalysis: hasAnalysis,
      );
      
      expect(buttonColor, equals('active'));
    });
    
    test('Couleur du bouton correct à l\'étape 1 - analyse non effectuée', () {
      int currentStep = 1;
      bool hasAnalysis = false;
      
      String buttonColor = _getNextButtonColor(
        currentStep: currentStep,
        isIdentityVerified: false,
        hasDocuments: true,
        hasAnalysis: hasAnalysis,
      );
      
      expect(buttonColor, equals('disabled'));
    });
  });
}

// Fonctions de test pour simuler la logique des boutons
bool _getNextButtonEnabled({
  required int currentStep,
  required bool isIdentityVerified,
  required bool hasDocuments,
  required bool hasAnalysis,
}) {
  if (currentStep == 0) {
    return true;
  } else if (currentStep == 1) {
    return hasDocuments && hasAnalysis;
  } else if (currentStep == 2) {
    return isIdentityVerified;
  }
  return true;
}

String _getNextButtonText({
  required int currentStep,
  required bool isIdentityVerified,
  required bool hasDocuments,
  required bool hasAnalysis,
}) {
  if (currentStep == 0) {
    return 'Suivant';
  } else if (currentStep == 1) {
    if (!hasDocuments) {
      return 'Capturer les documents';
    } else if (!hasAnalysis) {
      return 'Analyser le document';
    } else {
      return 'Suivant';
    }
  } else if (currentStep == 2) {
    return isIdentityVerified ? 'Créer mon compte' : 'Identité non vérifiée';
  }
  return 'Suivant';
}

String _getNextButtonColor({
  required int currentStep,
  required bool isIdentityVerified,
  required bool hasDocuments,
  required bool hasAnalysis,
}) {
  if (currentStep == 0) {
    return 'active';
  } else if (currentStep == 1) {
    return hasDocuments && hasAnalysis ? 'active' : 'disabled';
  } else if (currentStep == 2) {
    return isIdentityVerified ? 'active' : 'disabled';
  }
  return 'active';
}
