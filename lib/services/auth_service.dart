import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'firebase_service.dart';
import 'card_service.dart';
import 'gemini_service.dart';

class AuthService {
  final FirebaseFirestore? _firestore = FirebaseService.firestore;
  final CardService _cardService = CardService();
  
  // Variables pour gérer l'état de connexion
  Map<String, dynamic>? _currentUserData;
  String? _currentUserId;
  bool _isLoggedIn = false;

  /// Vérifie si un email existe déjà dans la base de données
  Future<bool> isEmailAlreadyExists(String email) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      QuerySnapshot querySnapshot = await _firestore!
          .collection('UTILISATEURS')
          .where('email', isEqualTo: email.toLowerCase().trim())
          .limit(1)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification de l\'email: $e');
      rethrow;
    }
  }

  /// Vérifie si un numéro de téléphone existe déjà dans la base de données
  Future<bool> isPhoneNumberAlreadyExists(String phoneNumber) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      QuerySnapshot querySnapshot = await _firestore!
          .collection('UTILISATEURS')
          .where('phoneNumber', isEqualTo: phoneNumber.trim())
          .limit(1)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification du numéro de téléphone: $e');
      rethrow;
    }
  }

  /// Inscription d'un nouvel utilisateur (stockage direct dans Firestore)
  Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
    // Nouveaux paramètres pour la vérification d'identité
    File? identityDocumentFront,
    File? identityDocumentBack,
    File? selfieVideo,
  }) async {
    try {
      print('Tentative d\'inscription pour: $email');
      print('Vérification de la connexion réseau...');
      
      // Vérifier que Firebase est initialisé
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      // Vérifier la connectivité réseau avec la collection UTILISATEURS
      try {
        await _firestore!.collection('UTILISATEURS').limit(1).get();
        print('Connexion Firestore OK - Collection UTILISATEURS accessible');
      } catch (e) {
        print('Erreur de connexion Firestore: $e');
        throw Exception('Erreur de connexion réseau. Vérifiez votre connexion Internet.');
      }
      
      // Vérifier si l'email existe déjà
      print('Vérification de l\'existence de l\'email...');
      bool emailExists = await isEmailAlreadyExists(email);
      if (emailExists) {
        throw Exception('Un compte avec cet email existe déjà. Veuillez utiliser un autre email ou vous connecter.');
      }
      
      // Vérifier si le numéro de téléphone existe déjà
      print('Vérification de l\'existence du numéro de téléphone...');
      bool phoneExists = await isPhoneNumberAlreadyExists(phoneNumber);
      if (phoneExists) {
        throw Exception('Un compte avec ce numéro de téléphone existe déjà. Veuillez utiliser un autre numéro ou vous connecter.');
      }
      
      // Créer un ID unique pour l'utilisateur
      final String userId = DateTime.now().millisecondsSinceEpoch.toString();
      
      // Créer le profil utilisateur directement dans Firestore - Collection "UTILISATEURS"
      print('Création du profil dans la collection UTILISATEURS...');
      final Map<String, dynamic> userData = {
        'uid': userId,
        'email': email.toLowerCase().trim(), // Normaliser l'email
        'password': password, // Note: En production, il faudrait hasher le mot de passe
        'fullName': fullName,
        'phoneNumber': phoneNumber,
        'createdAt': FieldValue.serverTimestamp(),
        'isVerified': false,
        'cardCount': 0, // Sera mis à jour après création de la carte gratuite
        'totalSpent': 0.0,
        'status': 'active',
        'lastLogin': FieldValue.serverTimestamp(),
        'hasFreeWelcomeCard': false, // Sera mis à jour après création
        
        // Nouvelles informations d'identité
        'identityVerification': {
          'idNumber': null, // Placeholder, sera mis à jour après vérification
          'dateOfBirth': null, // Placeholder, sera mis à jour après vérification
          'nationality': null, // Placeholder, sera mis à jour après vérification
          'documentType': null, // Placeholder, sera mis à jour après vérification
          'identityDocumentPath': null, // Placeholder, sera mis à jour après vérification
          'selfieVideoPath': null, // Placeholder, sera mis à jour après vérification
          'verificationStatus': 'verified', // Marquer comme vérifié car la vérification est déjà faite dans l'écran
          'submittedAt': FieldValue.serverTimestamp(),
          'verifiedAt': FieldValue.serverTimestamp(),
        },
      };
      
      await _firestore!.collection('UTILISATEURS').doc(userId).set(userData);

      // Sauvegarder les fichiers dans Firebase Storage
      if (identityDocumentFront != null) {
        await _saveIdentityDocument(userId, identityDocumentFront, 'front');
      }
      
      if (identityDocumentBack != null) {
        await _saveIdentityDocument(userId, identityDocumentBack, 'back');
      }
      
      if (selfieVideo != null) {
        await _saveSelfieVideo(userId, selfieVideo);
      }

      // Analyse automatique du document d'identité avec Gemini
      print('🔍 Début de l\'analyse automatique du document d\'identité...');
      Map<String, dynamic> documentAnalysis = {};
      
      if (identityDocumentFront != null) {
        try {
          documentAnalysis = await GeminiService.analyzeIdentityDocument(identityDocumentFront);
          
          print('✅ Analyse du document d\'identité terminée: $documentAnalysis');
          
          // Vérifier si l'analyse est valide
          if (GeminiService.isIdentityDocumentValid(documentAnalysis)) {
            final extractedData = documentAnalysis['extractedData'];
            final facialVectors = documentAnalysis['facialVectors'];
            
            // Vérifier l'unicité de la CNI
            print('🔍 Vérification de l\'unicité de la CNI...');
            final cniNumber = extractedData['cniNumber'];
            
            // Vérifier si cette CNI existe déjà
            final existingCniQuery = await _firestore!
                .collection('CNI_DATA')
                .where('cniNumber', isEqualTo: cniNumber)
                .get();
            
            if (existingCniQuery.docs.isNotEmpty) {
              print('❌ CNI déjà utilisée: $cniNumber');
              throw Exception('Cette carte d\'identité nationale (CNI) est déjà utilisée par un autre utilisateur. Chaque CNI ne peut être utilisée qu\'une seule fois.');
            }
            
            print('✅ CNI unique confirmée: $cniNumber');
            
            // Créer l'entrée dans la collection CNI_DATA
            final cniData = {
              'cniNumber': cniNumber,
              'surname': extractedData['surname'],
              'givenNames': extractedData['givenNames'],
              'dateOfBirth': extractedData['dateOfBirth'],
              'facialVectors': facialVectors,
              'userId': userId,
              'email': email,
              'phoneNumber': phoneNumber,
              'analysisResult': documentAnalysis,
              'createdAt': FieldValue.serverTimestamp(),
              'status': 'active',
              'verificationLevel': 'verified',
            };
            
            await _firestore!.collection('CNI_DATA').add(cniData);
            print('✅ Entrée CNI_DATA créée avec succès');
            
            // Mettre à jour le profil utilisateur avec les informations extraites
            await _firestore!.collection('UTILISATEURS').doc(userId).update({
              'identityVerification.documentAnalysis': documentAnalysis,
              'identityVerification.documentStatus': 'analyzed',
              'identityVerification.analyzedAt': FieldValue.serverTimestamp(),
              'identityVerification.cniNumber': cniNumber,
              'identityVerification.cniVerified': true,
              'identityVerification.cniVerifiedAt': FieldValue.serverTimestamp(),
              
              // Informations extraites du document
              'extractedIdentityData': {
                'surname': extractedData['surname'],
                'givenNames': extractedData['givenNames'],
                'dateOfBirth': extractedData['dateOfBirth'],
                'cniNumber': cniNumber,
                'extractionDate': FieldValue.serverTimestamp(),
                'confidence': documentAnalysis['confidence'],
                'faceQuality': documentAnalysis['faceQuality'],
                'imageQuality': documentAnalysis['imageQuality'],
                'facialVectors': facialVectors,
              },
              
              // Mettre à jour le nom complet si disponible
              'fullName': extractedData['surname'] != null && extractedData['givenNames'] != null 
                ? '${extractedData['surname']} ${extractedData['givenNames']}'
                : fullName,
            });
            
            print('✅ Informations d\'identité extraites et sauvegardées');
            print('📋 Nom extrait: ${extractedData['surname']}');
            print('📋 Prénoms extraits: ${extractedData['givenNames']}');
            print('📋 Date de naissance: ${extractedData['dateOfBirth']}');
            print('📋 Numéro CNI: $cniNumber');
            print('📋 Vecteurs faciaux: ${facialVectors?.length ?? 0} valeurs');
            
          } else {
            print('⚠️ Analyse du document d\'identité non valide');
            print('⚠️ Raison: ${documentAnalysis['message']}');
            
            // Marquer comme en attente d'analyse manuelle
            await _firestore!.collection('UTILISATEURS').doc(userId).update({
              'identityVerification.documentAnalysis': documentAnalysis,
              'identityVerification.documentStatus': 'pending_manual_review',
              'identityVerification.analyzedAt': FieldValue.serverTimestamp(),
            });
            
            throw Exception('L\'analyse du document d\'identité n\'a pas pu extraire toutes les informations requises. Veuillez réessayer avec une photo plus claire.');
          }
          
        } catch (e) {
          print('❌ Erreur lors de l\'analyse du document d\'identité: $e');
          
          // En cas d'erreur, marquer comme en attente
          documentAnalysis = {
            'success': false,
            'error': 'ANALYSIS_ERROR',
            'message': 'Erreur lors de l\'analyse: ${e.toString()}',
          };
          
          await _firestore!.collection('UTILISATEURS').doc(userId).update({
            'identityVerification.documentAnalysis': documentAnalysis,
            'identityVerification.documentStatus': 'analysis_failed',
            'identityVerification.analyzedAt': FieldValue.serverTimestamp(),
          });
          
          // Relancer l'erreur pour l'afficher à l'utilisateur
          rethrow;
        }
      } else {
        print('⚠️ Aucun document d\'identité recto fourni pour l\'analyse');
        throw Exception('Un document d\'identité valide est requis pour l\'inscription. Veuillez capturer le recto de votre CNI.');
      }

      // Note: La vérification d'identité avec Gemini est déjà faite dans l'écran d'inscription
      // Pas besoin de la refaire ici pour éviter les conflits et les blocages
      print('✅ Vérification d\'identité déjà effectuée dans l\'écran d\'inscription');

      print('Profil Firestore créé avec succès dans la collection UTILISATEURS');
      print('Utilisateur créé avec succès: $userId');
      
      // Créer automatiquement une carte gratuite de bienvenue
      print('Création de la carte gratuite de bienvenue...');
      try {
        final welcomeCard = await _cardService.createFreeWelcomeCard(
          userId: userId,
          userFullName: fullName,
        );
        
        // Mettre à jour le profil utilisateur pour indiquer qu'il a reçu sa carte gratuite
        await _firestore!.collection('UTILISATEURS').doc(userId).update({
          'hasFreeWelcomeCard': true,
          'welcomeCardId': welcomeCard['cardId'],
        });
        
        print('Carte gratuite de bienvenue créée avec succès: ${welcomeCard['cardId']}');
      } catch (cardError) {
        print('Erreur lors de la création de la carte gratuite: $cardError');
        // Ne pas faire échouer l'inscription si la carte échoue
        // L'utilisateur pourra la créer manuellement plus tard
      }
      
      // Connecter automatiquement l'utilisateur après l'inscription
      _currentUserData = userData;
      _currentUserId = userId;
      _isLoggedIn = true;
      
      return userData;
    } catch (e) {
      print('Erreur détaillée lors de l\'inscription: $e');
      print('Type d\'erreur: ${e.runtimeType}');
      
      // Gérer les erreurs spécifiques
      if (e.toString().contains('Un compte avec cet email existe déjà')) {
        rethrow; // Relancer l'erreur spécifique pour l'afficher à l'utilisateur
      } else if (e.toString().contains('Un compte avec ce numéro de téléphone existe déjà')) {
        rethrow; // Relancer l'erreur spécifique pour l'afficher à l'utilisateur
      } else if (e.toString().contains('network-request-failed')) {
        throw Exception('Erreur de connexion réseau. Vérifiez votre connexion Internet et réessayez.');
      } else if (e.toString().contains('permission-denied')) {
        throw Exception('Erreur de permission. Vérifiez la configuration Firestore.');
      } else {
        throw Exception('Erreur lors de l\'inscription: ${e.toString()}');
      }
    }
  }

  /// Connexion d'un utilisateur existant (vérification dans Firestore)
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      // Rechercher l'utilisateur dans Firestore
      QuerySnapshot querySnapshot = await _firestore!
          .collection('UTILISATEURS')
          .where('email', isEqualTo: email.toLowerCase().trim())
          .where('password', isEqualTo: password)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        throw Exception('Email ou mot de passe incorrect.');
      }
      
      // Récupérer les données de l'utilisateur
      Map<String, dynamic> userData = querySnapshot.docs.first.data() as Map<String, dynamic>;
      
      // Mettre à jour la dernière connexion
      await _firestore!
          .collection('UTILISATEURS')
          .doc(userData['uid'])
          .update({'lastLogin': FieldValue.serverTimestamp()});
      
      // Mettre à jour l'état de connexion
      _currentUserData = userData;
      _currentUserId = userData['uid'];
      _isLoggedIn = true;
      
      print('Connexion réussie: ${userData['uid']}');
      return userData;
    } catch (e) {
      print('Erreur lors de la connexion: $e');
      rethrow;
    }
  }

  /// Déconnexion
  Future<void> signOut() async {
    _currentUserData = null;
    _currentUserId = null;
    _isLoggedIn = false;
    print('Déconnexion réussie');
  }

  /// Obtient les informations du profil utilisateur
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      DocumentSnapshot doc = await _firestore!.collection('UTILISATEURS').doc(uid).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Erreur lors de la récupération du profil: $e');
      rethrow;
    }
  }

  /// Met à jour le profil utilisateur
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      await _firestore!.collection('UTILISATEURS').doc(uid).update(data);
      
      // Mettre à jour les données locales si c'est l'utilisateur actuel
      if (_currentUserId == uid) {
        _currentUserData = {..._currentUserData!, ...data};
      }
      
      print('Profil mis à jour avec succès');
    } catch (e) {
      print('Erreur lors de la mise à jour du profil: $e');
      rethrow;
    }
  }

  /// Vérifie s'il y a un utilisateur connecté
  bool get isUserLoggedIn => _isLoggedIn;

  /// Obtient l'utilisateur actuel
  Map<String, dynamic>? get currentUser => _currentUserData;

  /// Obtient l'ID de l'utilisateur actuel
  String? get currentUserId => _currentUserId;

  /// Stream des changements d'état d'authentification
  Stream<Map<String, dynamic>?> get authStateChanges => Stream.value(_currentUserData);

  /// Sauvegarde le document d'identité dans Firebase Storage
  Future<String> _saveIdentityDocument(String userId, File document, String type) async {
    try {
      final storage = FirebaseService.storage;
      if (storage == null) {
        throw Exception('Firebase Storage n\'est pas initialisé');
      }
      
      final ref = storage.ref('users/$userId/identity_document_$type.jpg');
      final uploadTask = ref.putFile(document);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      
      print('✅ Document d\'identité sauvegardé: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde du document: $e');
      rethrow;
    }
  }

  /// Sauvegarde la vidéo de vérification dans Firebase Storage
  Future<String> _saveSelfieVideo(String userId, File video) async {
    try {
      final storage = FirebaseService.storage;
      if (storage == null) {
        throw Exception('Firebase Storage n\'est pas initialisé');
      }
      
      final ref = storage.ref('users/$userId/selfie_video.mp4');
      final uploadTask = ref.putFile(video);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      
      print('✅ Vidéo de vérification sauvegardée: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde de la vidéo: $e');
      rethrow;
    }
  }
}
