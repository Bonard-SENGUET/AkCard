import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

class CardService {
  final FirebaseFirestore? _firestore = FirebaseService.firestore;

  /// Crée une carte gratuite offerte après l'inscription
  Future<Map<String, dynamic>> createFreeWelcomeCard({
    required String userId,
    required String userFullName,
  }) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      // Générer les détails de la carte
      final cardNumber = _generateCardNumber();
      final cvv = _generateCVV();
      final expiryDate = _generateFreeCardExpiryDate(); // 7 jours
      final cardId = _generateUniqueCardId();

      // Créer l'objet carte gratuite
      final cardData = {
        'cardId': cardId,
        'userId': userId,
        'cardNumber': cardNumber,
        'cvv': cvv,
        'expiryDate': expiryDate,
        'cardType': 'free_welcome',
        'balance': 0.0,
        'limit': 0.0,
        'currency': 'EUR',
        'status': 'active',
        'isBlocked': false,
        'isFreeCard': true,
        'hasPin': false,
        'pinCode': null,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': _getExpiryTimestamp(), // 7 jours à partir de maintenant
        'lastUsed': null,
        'transactionCount': 0,
        'cardHolderName': userFullName,
        'isVisible': true,
        'showBalance': false, // Le solde n'est visible que si cliqué
      };

      // Sauvegarder dans Firestore
      await _firestore!.collection('cards').doc(cardId).set(cardData);
      
      // Mettre à jour le compteur de cartes de l'utilisateur
      await _updateUserCardCount(userId);
      
      print('Carte gratuite de bienvenue créée avec succès: $cardId');
      return {
        'id': cardId,
        ...cardData,
      };
    } catch (e) {
      print('Erreur lors de la création de la carte gratuite: $e');
      rethrow;
    }
  }

  /// Génère un PIN de 4 chiffres pour une carte
  Future<void> generatePinForCard(String cardId, String pinCode) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      // Vérifier que le PIN fait 4 chiffres
      if (pinCode.length != 4 || !RegExp(r'^[0-9]{4}$').hasMatch(pinCode)) {
        throw Exception('Le PIN doit contenir exactement 4 chiffres.');
      }
      
      print('CardService: Tentative de génération du PIN pour la carte: $cardId');
      
      // Vérifier si la carte existe
      final cardDoc = await _firestore!.collection('cards').doc(cardId).get();
      
      if (!cardDoc.exists) {
        print('CardService: La carte $cardId n\'existe pas, création d\'un nouveau document');
        
        // Créer un nouveau document de carte avec le PIN
        final newCardData = {
          'cardId': cardId,
          'userId': 'home_user', // ID temporaire pour la carte du home
          'cardNumber': '4000123456789012',
          'cvv': '123',
          'expiryDate': '12/25',
          'cardType': 'free_welcome',
          'balance': 0.0,
          'limit': 0.0,
          'currency': 'EUR',
          'status': 'active',
          'isBlocked': false,
          'isFreeCard': true,
          'hasPin': true,
          'pinCode': pinCode,
          'createdAt': FieldValue.serverTimestamp(),
          'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 14))),
          'lastUsed': null,
          'transactionCount': 0,
          'cardHolderName': 'Titulaire',
          'isVisible': true,
          'showBalance': false,
        };
        
        await _firestore!.collection('cards').doc(cardId).set(newCardData);
        print('CardService: Nouvelle carte créée avec PIN pour: $cardId');
      } else {
        print('CardService: Mise à jour de la carte existante: $cardId');
        
        // Mettre à jour la carte existante avec le PIN
        await _firestore!.collection('cards').doc(cardId).update({
          'hasPin': true,
          'pinCode': pinCode,
          'pinCreatedAt': FieldValue.serverTimestamp(),
        });
      }
      
      print('CardService: PIN généré avec succès pour la carte: $cardId');
    } catch (e) {
      print('CardService: Erreur lors de la génération du PIN: $e');
      rethrow;
    }
  }

  /// Vérifie si une carte est expirée
  bool isCardExpired(Map<String, dynamic> cardData) {
    final expiresAt = cardData['expiresAt'] as Timestamp?;
    if (expiresAt == null) return false;
    
    final expiryDate = expiresAt.toDate();
    return DateTime.now().isAfter(expiryDate);
  }

  /// Vérifie si une carte est une carte gratuite
  bool isFreeCard(Map<String, dynamic> cardData) {
    return cardData['isFreeCard'] == true;
  }

  /// Obtient le solde d'une carte (visible seulement si cliquée)
  Future<double> getCardBalance(String cardId) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      final doc = await _firestore!.collection('cards').doc(cardId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return data['balance']?.toDouble() ?? 0.0;
      }
      return 0.0;
    } catch (e) {
      print('Erreur lors de la récupération du solde: $e');
      rethrow;
    }
  }

  /// Met à jour le solde d'une carte après une transaction
  Future<bool> updateCardBalance({
    required String cardId,
    required double amount,
    required String transactionType, // 'credit' ou 'debit'
    String? description,
  }) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      print('🔄 Mise à jour du solde de la carte: $cardId');
      print('💰 Montant: $amount FCFA');
      print('📊 Type: $transactionType');
      
      // Récupérer la carte actuelle
      final cardDoc = await _firestore!.collection('cards').doc(cardId).get();
      
      if (!cardDoc.exists) {
        throw Exception('Carte non trouvée: $cardId');
      }
      
      final cardData = cardDoc.data() as Map<String, dynamic>;
      final currentBalance = cardData['balance']?.toDouble() ?? 0.0;
      
      // Calculer le nouveau solde
      double newBalance;
      if (transactionType == 'credit') {
        newBalance = currentBalance + amount;
        print('💳 Ancien solde: $currentBalance FCFA');
        print('➕ Ajout: $amount FCFA');
        print('💳 Nouveau solde: $newBalance FCFA');
      } else if (transactionType == 'debit') {
        newBalance = currentBalance - amount;
        if (newBalance < 0) {
          throw Exception('Solde insuffisant pour cette transaction');
        }
        print('💳 Ancien solde: $currentBalance FCFA');
        print('➖ Débit: $amount FCFA');
        print('💳 Nouveau solde: $newBalance FCFA');
      } else {
        throw Exception('Type de transaction invalide: $transactionType');
      }
      
      // Mettre à jour le solde de la carte
      await _firestore!.collection('cards').doc(cardId).update({
        'balance': newBalance,
        'lastUsed': FieldValue.serverTimestamp(),
        'transactionCount': FieldValue.increment(1),
      });
      
      // Enregistrer la transaction dans l'historique
      final transactionData = {
        'cardId': cardId,
        'amount': amount,
        'type': transactionType,
        'description': description ?? 'Transaction via Campay',
        'oldBalance': currentBalance,
        'newBalance': newBalance,
        'currency': 'XAF',
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
        'operator': 'Campay',
        'paymentMethod': 'mobile_money',
      };
      
      await _firestore!.collection('transactions').add(transactionData);
      
      print('✅ Solde de la carte mis à jour avec succès !');
      return true;
      
    } catch (e) {
      print('❌ Erreur lors de la mise à jour du solde: $e');
      rethrow;
    }
  }

  /// Sauvegarde une transaction en attente dans Firestore
  Future<void> savePendingTransaction({
    required String transactionId,
    required String cardId,
    required String phone,
    required double amount,
    required String transactionType,
    required String status,
  }) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      final transactionData = {
        'transactionId': transactionId,
        'cardId': cardId,
        'phone': phone,
        'amount': amount,
        'transactionType': transactionType, // 'deposit' ou 'withdrawal'
        'status': status, // 'pending', 'completed', 'failed'
        'currency': 'XAF',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'description': transactionType == 'deposit' ? 'Dépôt en attente' : 'Retrait en attente',
        'operator': 'Campay',
        'paymentMethod': 'mobile_money',
      };
      
      await _firestore!.collection('pending_transactions').doc(transactionId).set(transactionData);
      
      print('✅ Transaction en attente sauvegardée: $transactionId');
      
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde de la transaction: $e');
      rethrow;
    }
  }

  /// Marque une transaction comme terminée
  Future<void> markTransactionAsCompleted({
    required String cardId,
    required String phone,
    required double amount,
    required String transactionType,
  }) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      // Rechercher la transaction en attente
      final querySnapshot = await _firestore!
          .collection('pending_transactions')
          .where('cardId', isEqualTo: cardId)
          .where('phone', isEqualTo: phone)
          .where('amount', isEqualTo: amount)
          .where('transactionType', isEqualTo: transactionType)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        
        // Marquer comme terminée
        await doc.reference.update({
          'status': 'completed',
          'updatedAt': FieldValue.serverTimestamp(),
          'completedAt': FieldValue.serverTimestamp(),
        });
        
        print('✅ Transaction marquée comme terminée: ${doc.id}');
      }
      
    } catch (e) {
      print('❌ Erreur lors de la finalisation de la transaction: $e');
      rethrow;
    }
  }

  /// Met à jour le compteur de cartes de l'utilisateur
  Future<void> _updateUserCardCount(String userId) async {
    try {
      final userRef = _firestore!.collection('UTILISATEURS').doc(userId);
      await userRef.update({
        'cardCount': FieldValue.increment(1),
      });
    } catch (e) {
      print('Erreur lors de la mise à jour du compteur de cartes: $e');
    }
  }

  /// Génère une date d'expiration pour la carte gratuite (7 jours)
  String _generateFreeCardExpiryDate() {
    final now = DateTime.now();
    final expiryDate = now.add(const Duration(days: 7));
    return '${expiryDate.day.toString().padLeft(2, '0')}/${expiryDate.month.toString().padLeft(2, '0')}/${expiryDate.year}';
  }

  /// Génère un timestamp d'expiration pour la carte gratuite
  Timestamp _getExpiryTimestamp() {
    final now = DateTime.now();
    final expiryDate = now.add(const Duration(days: 7));
    return Timestamp.fromDate(expiryDate);
  }

  /// Génère un ID unique pour la carte
  String _generateUniqueCardId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 10000).toString().padLeft(4, '0');
    return 'CARD_${timestamp}_$random';
  }

  /// Génère une carte Visa virtuelle
  Future<Map<String, dynamic>> generateVirtualCard({
    required String userId,
    required double limit,
    required String cardType, // 'single_use' ou 'multi_use'
    required String currency,
  }) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase n\'est pas initialisé. Veuillez redémarrer l\'application.');
      }
      
      // Générer les détails de la carte
      final cardNumber = _generateCardNumber();
      final cvv = _generateCVV();
      final expiryDate = _generateExpiryDate();

      // Créer l'objet carte
      final cardData = {
        'userId': userId,
        'cardNumber': cardNumber,
        'cvv': cvv,
        'expiryDate': expiryDate,
        'limit': limit,
        'balance': limit,
        'currency': currency,
        'cardType': cardType,
        'status': 'active',
        'isBlocked': false,
        'createdAt': FieldValue.serverTimestamp(),
        'lastUsed': null,
        'transactionCount': 0,
      };

      // Sauvegarder dans Firestore
      final docRef = await _firestore!.collection('cards').add(cardData);
      
      print('Carte virtuelle créée avec succès: ${docRef.id}');
      return {
        'id': docRef.id,
        ...cardData,
      };
    } catch (e) {
      print('Erreur lors de la création de la carte: $e');
      rethrow;
    }
  }

  /// Obtient toutes les cartes d'un utilisateur de manière synchrone
  Future<List<Map<String, dynamic>>> getUserCards(String userId) async {
    if (_firestore == null) {
      throw Exception('Firebase non initialisé');
    }
    
    try {
      print('CardService: Récupération synchrone des cartes pour userId = $userId');
      
      final querySnapshot = await _firestore!
          .collection('cards')
          .where('userId', isEqualTo: userId)
          .get();
      
      final cards = querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id; // Ajouter l'ID du document
        return data;
      }).toList();
      
      print('CardService: ${cards.length} cartes trouvées pour userId = $userId');
      return cards;
    } catch (e) {
      print('CardService: Erreur lors de la récupération synchrone des cartes: $e');
      rethrow;
    }
  }

  /// Obtient toutes les cartes d'un utilisateur en temps réel
  Stream<QuerySnapshot> getUserCardsStream(String userId) {
    if (_firestore == null) {
      print('CardService: Firebase non initialisé');
      return Stream.error(Exception('Firebase non initialisé'));
    }
    
    print('CardService: Recherche des cartes pour userId = $userId');
    
    try {
      return _firestore!
          .collection('cards')
          .where('userId', isEqualTo: userId)
          .snapshots();
    } catch (e) {
      print('CardService: Erreur lors de la recherche des cartes: $e');
      return Stream.error(e);
    }
  }

  /// Obtient les transactions en attente d'un utilisateur
  Stream<QuerySnapshot> getPendingTransactions(String userId) {
    if (_firestore == null) {
      return Stream.error(Exception('Firebase non initialisé'));
    }
    return _firestore!.collection('transactions').where('status', isEqualTo: 'pending').snapshots();
  }

  /// Vérifie le code PIN d'une carte
  Future<bool> verifyCardPin(String cardId, String pinCode) async {
    try {
      final cardDoc = await _firestore!.collection('cards').doc(cardId).get();
      if (cardDoc.exists) {
        final cardData = cardDoc.data() as Map<String, dynamic>;
        final storedPin = cardData['pinCode'] as String?;
        
        if (storedPin != null && storedPin == pinCode) {
          return true; // Code PIN correct
        } else {
          return false; // Code PIN incorrect
        }
      } else {
        throw Exception('Carte non trouvée');
      }
    } catch (e) {
      throw Exception('Erreur lors de la vérification du code PIN: $e');
    }
  }

  /// Récupère une carte par son ID
  Future<Map<String, dynamic>?> getCardById(String cardId) async {
    if (_firestore == null) {
      throw Exception('Firebase non initialisé');
    }
    final doc = await _firestore.collection('cards').doc(cardId).get();
    if (doc.exists) {
      return doc.data() as Map<String, dynamic>;
    }
    return null;
  }

  /// Supprime le code PIN d'une carte
  Future<void> removePinForCard(String cardId) async {
    if (_firestore == null) {
      throw Exception('Firebase non initialisé');
    }
    await _firestore.collection('cards').doc(cardId).update({
      'hasPin': false,
      'pinCode': null,
      'pinCreatedAt': null,
    });
  }

  // Méthodes privées pour la génération des détails de carte
  String _generateCardNumber() {
    // Générer un numéro de carte Visa (commence par 4)
    final random = DateTime.now().millisecondsSinceEpoch;
    final cardNumber = '4${random.toString().padLeft(15, '0')}';
    return cardNumber.substring(0, 16);
  }

  String _generateCVV() {
    final random = DateTime.now().microsecondsSinceEpoch;
    return (random % 1000).toString().padLeft(3, '0');
  }

  String _generateExpiryDate() {
    final now = DateTime.now();
    final expiryYear = now.year + 3;
    final expiryMonth = now.month;
    return '${expiryMonth.toString().padLeft(2, '0')}/${expiryYear.toString().substring(2)}';
  }
}

