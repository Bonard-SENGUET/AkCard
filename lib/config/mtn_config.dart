/// Configuration pour l'API MTN MoMo Cameroun
/// 
/// INSTRUCTIONS :
/// 1. Crée un compte sur https://momodeveloper.mtn.com/
/// 2. Remplace apiKey par ta vraie clé API
/// 3. phoneNumber n'est PAS le destinataire - c'est juste pour l'authentification
/// 4. Teste d'abord en mode sandbox avec de petits montants

class MtnConfig {
  // 🔑 TA CLÉ API MTN (à remplacer)
  // Pour RECEVOIR de l'argent (vers ta carte) - utilise la clé "Recouvrement"
  static const String apiKey = '02e432a6e86f475893389d53bec4da93'; // Clé Recouvrement pour recevoir de l'argent
  
  // 🌍 ENVIRONNEMENT
  static const String environment = 'sandbox'; // 'sandbox' ou 'mtncameroon'
  static const String baseUrl = 'https://sandbox.momodeveloper.mtn.com/collection/v1_0'; // Collection pour recevoir de l'argent
  
  // 💰 CONFIGURATION TRANSACTION
  static const String currency = 'XAF'; // FCFA Cameroun
  static const String countryCode = '237'; // Code pays Cameroun
  
  // ⚠️ SÉCURITÉ - TRANSACTIONS RÉELLES
  static const bool enableRealTransactions = true; // Toujours activé pour vraies transactions
  static const double maxTransactionAmount = 100.0; // Montant max en FCFA
  
  // 📱 MESSAGES
  static const String payerMessage = 'Dépôt sur AkCard - Entrez votre PIN pour valider';
  static const String payeeNote = 'Dépôt sur AkCard';
  
  // 🔄 TIMEOUTS
  static const Duration tokenTimeout = Duration(seconds: 30);
  static const Duration transactionTimeout = Duration(seconds: 60);
  
  // ✅ VALIDATION
  static bool get isConfigured {
    return apiKey != '74e8c34776af0c8ef962fcaf539adce90db7d1cd' && 
           apiKey.isNotEmpty;
  }
  
  static bool get canMakeRealTransactions {
    return isConfigured && enableRealTransactions;
  }
  
  /// Valide un montant de transaction
  static String? validateAmount(double amount) {
    if (amount <= 0) {
      return 'Le montant doit être positif';
    }
    if (amount > maxTransactionAmount) {
      return 'Le montant maximum est ${maxTransactionAmount.toStringAsFixed(0)} FCFA';
    }
    return null;
  }
  
  /// Valide un numéro de téléphone camerounais
  static String? validatePhoneNumber(String phone) {
    if (phone.isEmpty) {
      return 'Le numéro de téléphone est requis';
    }
    if (!RegExp(r'^[5679][0-9]{7,8}$').hasMatch(phone)) {
      return 'Numéro MTN Cameroun invalide (doit commencer par 5, 6, 7 ou 9)';
    }
    return null;
  }
  
  /// Formate un numéro de téléphone pour l'API
  static String formatPhoneForApi(String phone) {
    return '$countryCode$phone';
  }
  
  /// Obtient l'URL de l'environnement
  static String getEnvironmentUrl() {
    if (environment == 'mtncameroon') {
      return 'https://momodeveloper.mtn.com/collection/v1_0';
    }
    return baseUrl; // sandbox par défaut
  }
  
  // 📚 EXPLICATIONS IMPORTANTES :
  // 
  // 1. apiKey : C'est ta clé "Recouvrement" pour RECEVOIR de l'argent
  //    - Utilise cette clé pour recevoir de l'argent d'autres comptes MTN vers ta carte
  //    - C'est l'opposé de la clé "Retrait" qui sert à ENVOYER de l'argent
  // 
  // 2. L'API MTN MoMo n'a pas besoin de numéro de téléphone pour l'authentification
  //    - Seule la clé API (Subscription Key) est nécessaire
  //    - Le numéro de téléphone est utilisé uniquement pour identifier le destinataire
  // 
  // 3. Les vrais destinataires : Sont saisis par l'utilisateur de ton app
  //    - L'utilisateur entre n'importe quel numéro MTN
  //    - Ton app envoie la demande VERS ce numéro
  //    - Le destinataire reçoit le SMS et entre son PIN
  //    - L'argent est DÉBITÉ du compte MTN MoMo du destinataire
  //    - Et CRÉDITÉ sur ta carte AkCard
}
