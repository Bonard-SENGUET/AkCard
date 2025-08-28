class CampayConfig {
  // 🔑 TA CLÉ API CAMPAY (à remplacer après inscription)
  static const String apiKey = '74e8c34776af0c8ef962fcaf539adce90db7d1cd';
  
  // 🆔 IDENTIFIANT DE L'APPLICATION (pour la liaison avec Campay)
  static const String appId = 'JNAoRROHEsE6ZS_lkLHgDH-bGjJV9yDPVC1zZw9_LmlZ8lbwUY_kXx6Op0LYHC1zj8m1ASi-29vAnYXs7MLgxg';
  
  // 🔐 CLÉ WEBHOOK (pour sécuriser les notifications Firebase)
  static const String webhookKey = 'bhUvdNFEzW-U4r4axJ6KlxDIDYSjvjZZrCGVMM_V-Y361kyh0OF3q3V_ql4Zm3HXXR7aPgMCuefGODbkUthR0A';
  
  // 👤 NOM D'UTILISATEUR DE L'APPLICATION
  static const String appUsername = 'OF9BcOdOvI1ThM1_ntXoFoYM5-LlSlBWZqkdK2srBRI2fhFCZFKwm1H9QL8vGuNq62wI6XVcrO3rlx809vtK_g';
  
  // 📱 NUMÉROS DE RETRAIT CONFIGURÉS DANS CAMPAY
  static const String mtnWithdrawalNumber = '237650907897'; // Sans le + pour tester
  static const String orangeWithdrawalNumber = '237671234567'; // Sans le + pour tester
  
  // 🌍 ENVIRONNEMENT
  static const String environment = 'demo'; // 'demo', 'test' ou 'live'
  static const String baseUrl = 'https://demo.campay.net/api';
  
  // 💰 CONFIGURATION TRANSACTION
  static const String currency = 'XAF'; // FCFA Cameroun
  static const String countryCode = 'CM'; // Code pays Cameroun
  static const double maxTransactionAmount = 50000.0; // Montant max en FCFA (50,000 FCFA)
  
  // 📱 MÉTHODES DE PAIEMENT SUPPORTÉES
  static const List<String> supportedMethods = [
    'mtn',           // MTN Mobile Money
    'orange',        // Orange Money
    'moov',          // Moov Money
    'card',          // Cartes bancaires
    'bank',          // Virements bancaires
  ];
  
  // ⚠️ SÉCURITÉ - TRANSACTIONS RÉELLES
  static const bool enableRealTransactions = false; // Désactivé par défaut (mode demo)
  
  // 📱 MESSAGES
  static const String defaultMessage = 'Paiement AkCard via Campay';
  
  // 🔄 TIMEOUTS
  static const Duration transactionTimeout = Duration(seconds: 60);
  static const Duration webhookTimeout = Duration(seconds: 30);
  
  // ✅ VALIDATION
  static bool get isConfigured {
    return apiKey.isNotEmpty && apiKey != 'YOUR_CAMPAY_API_KEY_HERE';
  }
  
  static bool get canMakeRealTransactions {
    return isConfigured && enableRealTransactions && environment == 'demo';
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
    
    // Nettoyer le numéro
    String cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    
    // Formats acceptés pour Campay
    if (cleanPhone.startsWith('+237')) {
      // Format international complet
      if (cleanPhone.length == 13) {
        return null; // Valide
      } else {
        return 'Numéro international invalide (doit faire exactement 13 caractères: +237XXXXXXXXX)';
      }
    } else if (cleanPhone.startsWith('237')) {
      // Format sans +
      if (cleanPhone.length == 12) {
        return null; // Valide
      } else {
        return 'Numéro sans + invalide (doit faire exactement 12 caractères: 237XXXXXXXXX)';
      }
    } else if (cleanPhone.startsWith('0')) {
      // Format local avec 0
      if (cleanPhone.length == 10) {
        return null; // Valide
      } else {
        return 'Numéro local invalide (doit faire exactement 10 caractères: 0XXXXXXXXX)';
      }
    } else if (RegExp(r'^[5679][0-9]{7,8}$').hasMatch(cleanPhone)) {
      // Format local sans 0
      if (cleanPhone.length == 8 || cleanPhone.length == 9) {
        return null; // Valide
      } else {
        return 'Numéro local invalide (doit faire 8 ou 9 chiffres)';
      }
    } else {
      return 'Format de numéro invalide. Utilisez:\n• +237XXXXXXXXX (13 caractères)\n• 237XXXXXXXXX (12 caractères)\n• 0XXXXXXXXX (10 caractères)\n• XXXXXXXX (8-9 caractères)';
    }
  }
  
  /// Formate un numéro de téléphone pour l'API
  static String formatPhoneForApi(String phone) {
    // Campay attend le format international complet sans espaces
    String cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    
    // ESSAI: Format international avec +
    if (cleanPhone.startsWith('+237')) {
      return cleanPhone; // Format international complet
    } else if (cleanPhone.startsWith('237')) {
      // Ajouter le + pour format international
      return '+$cleanPhone';
    } else if (cleanPhone.startsWith('0')) {
      // Enlever le 0 et ajouter +237
      return '+237${cleanPhone.substring(1)}';
    } else {
      // Ajouter +237
      return '+237$cleanPhone';
    }
  }
  
  /// Obtient l'URL de l'environnement
  static String getEnvironmentUrl() {
    if (environment == 'live') {
      return 'https://campay.net/api';
    } else if (environment == 'demo') {
      return 'https://demo.campay.net/api';
    } else if (environment == 'test') {
      return 'https://test.campay.net/api';
    }
    return 'https://demo.campay.net/api'; // Par défaut demo
  }
  
  /// Obtient l'URL de l'interface de paiement
  static String getPaymentUrl() {
    if (environment == 'live') {
      return 'https://campay.net/pay';
    } else if (environment == 'demo') {
      return 'https://demo.campay.net/pay';
    } else if (environment == 'test') {
      return 'https://test.campay.net/pay';
    }
    return 'https://demo.campay.net/pay'; // Par défaut demo
  }
  
  // 📚 EXPLICATIONS IMPORTANTES :
  // 
  // 1. CAMPAY est un agrégateur spécialement conçu pour l'Afrique :
  //    - MTN MoMo Cameroun
  //    - Orange Money Cameroun
  //    - Moov Money Cameroun
  //    - Cartes bancaires internationales
  //    - Virements bancaires
  // 
  // 2. Avantages par rapport à l'API MTN directe :
  //    - Pas besoin d'approbation MTN/Orange
  //    - Supporte TOUTES les méthodes de paiement
  //    - Interface utilisateur intégrée
  //    - Gestion automatique des webhooks
  //    - Support technique local
  // 
  // 3. Processus de paiement :
  //    - L'utilisateur choisit sa méthode de paiement
  //    - Redirection vers l'interface Campay
  //    - Paiement sécurisé
  //    - Retour automatique vers ton app
  //    - Webhook pour confirmer la transaction
  // 
  // 4. UTILISATION DES CLÉS :
  //    - apiKey : Pour les transactions (dépôts/retraits)
  //    - appId : Pour identifier ton app dans Campay
  //    - webhookKey : Pour sécuriser les notifications Firebase
}
