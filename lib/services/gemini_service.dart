import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  static const String _apiKey = 'AIzaSyAnqMy3y27YTC8Bn84w6yQMtzYsWoCrioE';
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';
  
  /// Compare deux visages et retourne un score de ressemblance
  static Future<Map<String, dynamic>> compareFaces({
    required File identityDocumentFront,
    required File selfiePhoto,
  }) async {
    try {
      print('🔍 Début de la comparaison des visages avec Gemini');
      
      // Convertir les images en base64
      final List<int> identityBytes = await identityDocumentFront.readAsBytes();
      final List<int> selfieBytes = await selfiePhoto.readAsBytes();
      
      final String identityBase64 = base64Encode(identityBytes);
      final String selfieBase64 = base64Encode(selfieBytes);
      
      // Préparer la requête pour Gemini
      final Map<String, dynamic> requestBody = {
        'contents': [
          {
            'parts': [
              {
                'text': '''
                Analyse ces deux photos et compare les visages. 
                
                Photo 1 (Recto CNI): C'est la photo officielle sur la carte d'identité
                Photo 2 (Selfie): C'est la photo prise par l'utilisateur
                
                Instructions:
                1. Compte le nombre de visages dans chaque photo
                2. Vérifie qu'il y a exactement UN visage dans chaque photo
                3. Si c'est le cas, compare les caractéristiques faciales (yeux, nez, bouche, forme du visage)
                4. Évalue la ressemblance sur une échelle de 0 à 100
                5. Détermine si c'est probablement la même personne
                
                IMPORTANT: Si il n'y a aucun visage ou plus d'un visage dans l'une des photos, réponds:
                {
                  "success": false,
                  "error": "VISAGE_MULTIPLE_OR_MISSING",
                  "message": "Un seul visage est requis pour la vérification d'identité. Veuillez prendre une photo claire avec un seul visage visible.",
                  "similarity_score": 0,
                  "is_same_person": false,
                  "confidence": "none"
                }
                
                Si les visages sont clairement visibles et uniques, réponds au format JSON suivant:
                {
                  "success": true,
                  "similarity_score": 85,
                  "is_same_person": true,
                  "confidence": "high",
                  "analysis": "Les caractéristiques faciales correspondent à 85%",
                  "recommendation": "Approuver l'identité"
                }
                
                Si les visages ne sont pas clairement visibles, réponds:
                {
                  "success": false,
                  "error": "VISAGE_NOT_CLEAR",
                  "message": "Visages non clairement visibles. Veuillez prendre une photo plus claire.",
                  "similarity_score": 0,
                  "is_same_person": false,
                  "confidence": "low"
                }
                '''
              },
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': identityBase64
                }
              },
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': selfieBase64
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.1,
          'topK': 32,
          'topP': 1,
          'maxOutputTokens': 2048,
        }
      };
      
      // Faire la requête à l'API Gemini
      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );
      
      print('📡 Réponse Gemini: ${response.statusCode}');
      print('📄 Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final String content = responseData['candidates'][0]['content']['parts'][0]['text'];
        
        // Extraire le JSON de la réponse
        final String jsonMatch = RegExp(r'\{.*\}', dotAll: true).firstMatch(content)?.group(0) ?? '{}';
        final Map<String, dynamic> result = jsonDecode(jsonMatch);
        
        print('✅ Analyse Gemini réussie: $result');
        
        return {
          'success': result['success'] ?? false,
          'error': result['error'],
          'message': result['message'],
          'similarity_score': result['similarity_score'] ?? 0,
          'is_same_person': result['is_same_person'] ?? false,
          'confidence': result['confidence'] ?? 'none',
          'analysis': result['analysis'] ?? 'Analyse non disponible',
          'recommendation': result['recommendation'] ?? 'Aucune recommandation',
          'raw_response': content,
        };
      } else {
        print('❌ Erreur Gemini: ${response.statusCode} - ${response.body}');
        throw Exception('Erreur API Gemini: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Erreur service Gemini: $e');
      return {
        'success': false,
        'error': 'API_ERROR',
        'message': 'Erreur lors de la vérification. Veuillez réessayer.',
        'similarity_score': 0,
        'is_same_person': false,
        'confidence': 'error',
        'analysis': 'Erreur lors de l\'analyse',
        'recommendation': 'Réessayer plus tard',
      };
    }
  }
  
  /// Vérifie si un score de ressemblance est suffisant pour valider l'identité
  static bool isIdentityValid(Map<String, dynamic> comparisonResult) {
    if (!comparisonResult['success']) return false;
    
    final int similarityScore = comparisonResult['similarity_score'] ?? 0;
    final bool isSamePerson = comparisonResult['is_same_person'] ?? false;
    final String confidence = comparisonResult['confidence'] ?? 'low';
    
    // Critères de validation:
    // - Score de ressemblance >= 70%
    // - Même personne confirmée
    // - Confiance élevée ou moyenne
    return similarityScore >= 70 && 
           isSamePerson && 
           (confidence == 'high' || confidence == 'medium');
  }
  
  /// Obtient un message utilisateur basé sur le résultat de la comparaison
  static String getUserMessage(Map<String, dynamic> comparisonResult) {
    if (!comparisonResult['success']) {
      // Gérer les différents types d'erreurs
      final String? errorType = comparisonResult['error'];
      final String? customMessage = comparisonResult['message'];
      
      if (customMessage != null) {
        return customMessage;
      }
      
      switch (errorType) {
        case 'VISAGE_MULTIPLE_OR_MISSING':
          return '❌ Un seul visage est requis pour la vérification d\'identité. Veuillez prendre une photo claire avec un seul visage visible.';
        case 'VISAGE_NOT_CLEAR':
          return '❌ Visages non clairement visibles. Veuillez prendre une photo plus claire.';
        case 'API_ERROR':
          return '❌ Erreur lors de la vérification. Veuillez réessayer.';
        default:
          return '❌ Erreur lors de la vérification. Veuillez réessayer.';
      }
    }
    
    final int similarityScore = comparisonResult['similarity_score'] ?? 0;
    final bool isSamePerson = comparisonResult['is_same_person'] ?? false;
    
    if (isSamePerson && similarityScore >= 70) {
      return '✅ Identité vérifiée avec succès !';
    } else if (similarityScore >= 50) {
      return '⚠️ Ressemblance partielle ($similarityScore%). Veuillez prendre une photo plus claire.';
    } else {
      return '❌ Identité non vérifiée. Score de ressemblance trop faible: $similarityScore%';
    }
  }
  
  /// Obtient le message de traitement en cours
  static String getProcessingMessage() {
    return '🔄 Traitement en cours...';
  }

  /// Analyse le recto d'une carte d'identité pour extraire les informations
  static Future<Map<String, dynamic>> analyzeIdentityDocument(File identityDocumentFront) async {
    try {
      print('🔍 Début de l\'analyse du document d\'identité...');
      
      // Convertir l'image en base64
      final List<int> imageBytes = await identityDocumentFront.readAsBytes();
      final String base64Image = base64Encode(imageBytes);
      
      // Construire le prompt pour l'analyse
      final String prompt = '''
Analyse cette carte d'identité et extrait les informations suivantes au format JSON :

1. **Vérification du visage :**
   - Y a-t-il un visage visible sur la photo ?
   - Le visage est-il clairement identifiable ?

2. **Informations personnelles :**
   - NOM/SURNAME (nom de famille)
   - PRENOMS/GIVEN NAMES (prénoms)
   - DATE DE NAISSANCE/DATE OF BIRTH (format: DD/MM/YYYY)
   - NUMERO DE LA CNI (numéro d'identité national)

3. **Qualité de l'image :**
   - L'image est-elle claire et lisible ?
   - Y a-t-il des reflets ou ombres qui gênent la lecture ?

4. **Vecteurs faciaux :**
   - Génère des vecteurs faciaux uniques pour ce visage
   - Format: tableau de 128 valeurs numériques (simulation)

Réponds UNIQUEMENT au format JSON suivant :
{
  "success": true/false,
  "hasFace": true/false,
  "faceQuality": "excellent/good/fair/poor",
  "extractedData": {
    "surname": "NOM_EXTRAIT",
    "givenNames": "PRENOMS_EXTRAITS",
    "dateOfBirth": "DD/MM/YYYY",
    "cniNumber": "NUMERO_CNI_EXTRAIT"
  },
  "facialVectors": [0.123, -0.456, 0.789, ...],
  "imageQuality": "excellent/good/fair/poor",
  "confidence": "high/medium/low",
  "message": "Message descriptif de l'analyse"
}

Si l'image ne contient pas de visage ou si les informations ne sont pas lisibles, réponds :
{
  "success": false,
  "error": "NO_FACE_OR_UNREADABLE",
  "message": "Aucun visage visible ou informations illisibles sur la carte d'identité",
  "hasFace": false,
  "extractedData": null,
  "facialVectors": null,
  "imageQuality": "poor",
  "confidence": "none"
}

IMPORTANT : 
- Réponds UNIQUEMENT en JSON valide
- N'ajoute aucun texte avant ou après le JSON
- Extrais exactement les informations demandées
- Évalue la qualité de l'image et du visage
- Génère des vecteurs faciaux uniques (simulation de 128 valeurs)
''';

      // Appeler l'API Gemini en utilisant la logique existante
      final response = await _callGeminiAPIForDocument(prompt, base64Image);
      
      if (response == null) {
        throw Exception('Réponse vide de l\'API Gemini');
      }

      print('🔍 Réponse Gemini reçue: $response');

      // Parser la réponse JSON
      final Map<String, dynamic> result = json.decode(response);
      
      print('✅ Analyse du document d\'identité terminée');
      return result;
      
    } catch (e) {
      print('❌ Erreur lors de l\'analyse du document d\'identité: $e');
      
      return {
        'success': false,
        'error': 'ANALYSIS_ERROR',
        'message': 'Erreur lors de l\'analyse du document: ${e.toString()}',
        'hasFace': false,
        'extractedData': null,
        'facialVectors': null,
        'imageQuality': 'unknown',
        'confidence': 'none'
      };
    }
  }

  /// Vérifie si un document d'identité est valide
  static bool isIdentityDocumentValid(Map<String, dynamic> analysisResult) {
    if (!analysisResult['success']) {
      return false;
    }
    
    // Vérifier qu'il y a un visage
    if (analysisResult['hasFace'] != true) {
      return false;
    }
    
    // Vérifier que les données essentielles sont présentes
    final extractedData = analysisResult['extractedData'];
    if (extractedData == null) {
      return false;
    }
    
    // Vérifier que les champs obligatoires sont remplis
    final surname = extractedData['surname'];
    final givenNames = extractedData['givenNames'];
    final dateOfBirth = extractedData['dateOfBirth'];
    final cniNumber = extractedData['cniNumber'];
    
    return surname != null && 
           surname.toString().isNotEmpty &&
           givenNames != null && 
           givenNames.toString().isNotEmpty &&
           dateOfBirth != null && 
           dateOfBirth.toString().isNotEmpty &&
           cniNumber != null &&
           cniNumber.toString().isNotEmpty;
  }

  /// Vérifie si un document d'identité a été analysé
  static bool isDocumentAnalyzed(Map<String, dynamic>? analysisResult) {
    if (analysisResult == null) return false;
    return analysisResult['success'] == true && 
           analysisResult['hasFace'] == true &&
           analysisResult['extractedData'] != null;
  }

  /// Obtient un message utilisateur pour l'analyse du document
  static String getDocumentAnalysisMessage(Map<String, dynamic> analysisResult) {
    if (!analysisResult['success']) {
      final String? errorType = analysisResult['error'];
      final String? customMessage = analysisResult['message'];
      
      if (customMessage != null) {
        return customMessage;
      }
      
      switch (errorType) {
        case 'NO_FACE_OR_UNREADABLE':
          return '❌ Aucun visage visible ou informations illisibles sur la carte d\'identité. Veuillez prendre une photo plus claire.';
        case 'ANALYSIS_ERROR':
          return '❌ Erreur lors de l\'analyse du document. Veuillez réessayer.';
        default:
          return '❌ Erreur lors de l\'analyse du document d\'identité.';
      }
    }
    
    // Document valide
    final extractedData = analysisResult['extractedData'];
    final faceQuality = analysisResult['faceQuality'];
    final imageQuality = analysisResult['imageQuality'];
    
    String message = '✅ Document d\'identité analysé avec succès !\n\n';
    message += '📋 Informations extraites :\n';
    message += '• Nom : ${extractedData['surname']}\n';
    message += '• Prénoms : ${extractedData['givenNames']}\n';
    message += '• Date de naissance : ${extractedData['dateOfBirth']}\n';
    message += '• Numéro CNI : ${extractedData['cniNumber']}\n\n';
    message += '📸 Qualité : Visage $faceQuality, Image $imageQuality';
    
    return message;
  }

  /// Appelle l'API Gemini pour l'analyse de document (méthode privée)
  static Future<String?> _callGeminiAPIForDocument(String prompt, String base64Image) async {
    try {
      final requestBody = {
        'contents': [
          {
            'parts': [
              {
                'text': prompt,
              },
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': base64Image,
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.1,
          'topK': 1,
          'topP': 1,
          'maxOutputTokens': 2048,
        },
      };

      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );
      
      print('📡 Réponse Gemini pour document: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final String content = responseData['candidates'][0]['content']['parts'][0]['text'];
        
        // Extraire le JSON de la réponse
        final String jsonMatch = RegExp(r'\{.*\}', dotAll: true).firstMatch(content)?.group(0) ?? '{}';
        
        print('✅ Analyse Gemini pour document réussie');
        return jsonMatch;
      } else {
        print('❌ Erreur Gemini pour document: ${response.statusCode} - ${response.body}');
        throw Exception('Erreur API Gemini: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Erreur service Gemini pour document: $e');
      rethrow;
    }
  }
}
