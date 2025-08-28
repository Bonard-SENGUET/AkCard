import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/campay_config.dart';

class CampayService {
  static final CampayService _instance = CampayService._internal();
  factory CampayService() => _instance;
  CampayService._internal();

  Future<Map<String, dynamic>> initiatePayment({
    required String amount,
    required String phone,
    required String description,
    required String orderId,
    String? customerName,
    String? customerEmail,
    String? paymentMethod = 'mtn',
  }) async {
    try {
      print('🚀 CAMPAY SERVICE - DÉBUT initiatePayment');
      print('💰 Montant: $amount');
      print('📱 Téléphone utilisateur: $phone');
      print('📝 Description: $description');
      print('🆔 Order ID: $orderId');
      print('📱 Méthode: $paymentMethod');
      
      if (!CampayConfig.isConfigured) {
        print('❌ Configuration Campay manquante !');
        throw Exception('Configuration Campay manquante. Veuillez configurer votre clé API.');
      }
      
      print('✅ Configuration Campay OK');
      print('🔑 API Key: ${CampayConfig.apiKey.substring(0, 10)}...');
      print('🆔 App ID: ${CampayConfig.appId.substring(0, 10)}...');
      print('👤 Username: ${CampayConfig.appUsername.substring(0, 10)}...');
      
      // CORRECTION : Utiliser l'endpoint COLLECT pour demander de l'argent à l'utilisateur
      final url = '${CampayConfig.getEnvironmentUrl()}/collect/';
      print('🌐 URL: $url');
      
      // Headers avec toutes les informations d'identification
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Token ${CampayConfig.apiKey}',
        'X-App-ID': CampayConfig.appId,
        'X-App-Username': CampayConfig.appUsername,
      };
      
      print('📋 Headers: $headers');
      
      // FORMATER le numéro de téléphone de l'utilisateur selon la documentation Campay
      // La documentation montre : "2376XXXXXXXX" (sans +)
      String formattedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (formattedPhone.startsWith('0')) {
        formattedPhone = '237${formattedPhone.substring(1)}';
      } else if (!formattedPhone.startsWith('237')) {
        formattedPhone = '237$formattedPhone';
      }
      
      print('📱 Numéro utilisateur original: $phone');
      print('📱 Numéro formaté pour Campay: $formattedPhone');
      
      // CORRECTION : Utiliser le numéro de l'utilisateur (pas le numéro de retrait)
      final body = {
        'amount': amount,
        'from': formattedPhone, // L'utilisateur qui va payer (selon la documentation)
        'description': description,
        'external_reference': orderId,
        'payment_method': paymentMethod,
        'customer_name': customerName ?? 'Client AkCard',
        'customer_email': customerEmail ?? 'client@akcard.com',
        'metadata': {
          'app_id': CampayConfig.appId,
          'app_name': 'AkCard',
          'transaction_type': 'collection', // Demande de paiement
          'user_agent': 'AkCard Mobile App',
        },
      };
      
      print('📄 Body: $body');
      print('🚀 Initiation Campay COLLECT: $url');
      print('📱 Méthode: $paymentMethod');
      print('💰 Montant: $amount ${CampayConfig.currency}');
      print('📞 Numéro utilisateur: $formattedPhone');
      print('🔄 Type: Demande de paiement (collection)');
      print('💡 LOGIQUE: L\'utilisateur reçoit un SMS et entre son PIN !');
      
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      );
      
      print('📡 Réponse Campay: ${response.statusCode}');
      print('📄 Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Succès Campay: $data');
        
        // Selon la documentation, la réponse contient :
        // - reference: UUID pour vérifier le statut
        // - ussd_code: code à composer (ex: *126# pour MTN)
        // - operator: mtn ou orange
        
        return {
          'success': true,
          'reference': data['reference'],
          'ussd_code': data['ussd_code'],
          'operator': data['operator'],
          'orderId': orderId,
          'message': 'Demande de paiement envoyée ! L\'utilisateur doit composer ${data['ussd_code']} et entrer son PIN',
          'appId': CampayConfig.appId,
          'next_step': 'L\'utilisateur reçoit un SMS et doit composer le code USSD pour valider avec son PIN',
        };
      } else {
        print('❌ Erreur Campay: ${response.statusCode} - ${response.body}');
        throw Exception('Erreur lors de l\'initiation de la demande de paiement: ${response.body}');
      }
    } catch (e) {
      print('❌ Erreur service Campay: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      throw Exception('Erreur service Campay: $e');
    }
  }

  /// Initie un retrait de la carte vers un compte mobile (endpoint /withdraw/)
  Future<Map<String, dynamic>> initiateWithdrawal({
    required String amount,
    required String phone,
    required String description,
    required String orderId,
    String? customerName,
    String? customerEmail,
    String? paymentMethod = 'mtn',
  }) async {
    try {
      print('🚀 CAMPAY SERVICE - DÉBUT initiateWithdrawal (RETRAIT)');
      print('💰 Montant: $amount');
      print('📱 Téléphone destinataire: $phone');
      print('📝 Description: $description');
      print('🆔 Order ID: $orderId');
      print('📱 Méthode: $paymentMethod');
      
      if (!CampayConfig.isConfigured) {
        print('❌ Configuration Campay manquante !');
        throw Exception('Configuration Campay manquante. Veuillez configurer votre clé API.');
      }
      
      print('✅ Configuration Campay OK');
      print('🔑 API Key: ${CampayConfig.apiKey.substring(0, 10)}...');
      print('🆔 App ID: ${CampayConfig.appId.substring(0, 10)}...');
      print('👤 Username: ${CampayConfig.appUsername.substring(0, 10)}...');
      
      // Utiliser l'endpoint WITHDRAW pour retirer de l'argent de la carte
      final url = '${CampayConfig.getEnvironmentUrl()}/withdraw/';
      print('🌐 URL: $url');
      
      // Headers avec toutes les informations d'identification
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Token ${CampayConfig.apiKey}',
        'X-App-ID': CampayConfig.appId,
        'X-App-Username': CampayConfig.appUsername,
      };
      
      print('📋 Headers: $headers');
      
      // FORMATER le numéro de téléphone selon la documentation Campay
      // La documentation montre : "2376XXXXXXXX" (sans +)
      String formattedPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
      if (formattedPhone.startsWith('0')) {
        formattedPhone = '237${formattedPhone.substring(1)}';
      } else if (!formattedPhone.startsWith('237')) {
        formattedPhone = '237$formattedPhone';
      }
      
      print('📱 Numéro destinataire original: $phone');
      print('📱 Numéro formaté pour Campay: $formattedPhone');
      
      // CORRECTION : Utiliser le champ 'to' pour l'endpoint /withdraw/
      final body = {
        'amount': amount,
        'to': formattedPhone, // Le destinataire qui va recevoir l'argent
        'description': description,
        'external_reference': orderId,
        'metadata': {
          'app_id': CampayConfig.appId,
          'app_name': 'AkCard',
          'transaction_type': 'withdrawal', // Retrait de la carte
          'user_agent': 'AkCard Mobile App',
        },
      };
      
      print('📄 Body: $body');
      print('🚀 Initiation Campay WITHDRAW: $url');
      print('📱 Méthode: $paymentMethod');
      print('💰 Montant: $amount ${CampayConfig.currency}');
      print('📞 Numéro destinataire: $formattedPhone');
      print('🔄 Type: Retrait de la carte (withdrawal)');
      print('💡 LOGIQUE: L\'argent est retiré de la carte et envoyé au numéro mobile !');
      
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      );
      
      print('📡 Réponse Campay: ${response.statusCode}');
      print('📄 Body: ${response.body}');
      
      if (response.statusCode == 200) {
        // L'endpoint /withdraw/ ne retourne pas de body selon la documentation
        print('✅ Retrait initié avec succès !');
        return {
          'success': true,
          'reference': orderId, // Utiliser l'orderId comme référence
          'orderId': orderId,
          'message': 'Retrait initié avec succès ! L\'argent sera envoyé au numéro $formattedPhone',
          'appId': CampayConfig.appId,
          'next_step': 'Vérifier le statut de la transaction pour confirmer le retrait',
        };
      } else {
        print('❌ Erreur Campay: ${response.statusCode} - ${response.body}');
        throw Exception('Erreur lors de l\'initiation du retrait: ${response.body}');
      }
    } catch (e) {
      print('❌ Erreur service Campay: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      throw Exception('Erreur service Campay: $e');
    }
  }

  Future<Map<String, dynamic>> verifyPayment({
    required String reference,
    String? orderId,
  }) async {
    try {
      if (!CampayConfig.isConfigured) {
        throw Exception('Configuration Campay manquante.');
      }
      
      final url = '${CampayConfig.getEnvironmentUrl()}/transaction/$reference/';
      
      final headers = {
        'Authorization': 'Token ${CampayConfig.apiKey}',
        'X-App-ID': CampayConfig.appId,
      };
      
      print('🔍 Vérification Campay: $url');
      print('🔑 Référence: $reference');
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );
      
      print('📡 Réponse vérification: ${response.statusCode}');
      print('📄 Body vérification: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Logs détaillés pour le débogage
        print('✅ Statut transaction: ${data['status']}');
        print('💰 Montant: ${data['amount']}');
        print('📱 Opérateur: ${data['operator']}');
        print('📞 Téléphone: ${data['phone_number']}');
        print('🆔 Code opérateur: ${data['code']}');
        print('🔄 Référence opérateur: ${data['operator_reference']}');
        
        return {
          'success': true,
          'status': data['status']?.toString().toLowerCase() ?? 'unknown',
          'amount': data['amount']?.toDouble() ?? 0.0,
          'currency': data['currency'] ?? 'XAF',
          'phone': data['phone_number'],
          'reference': reference,
          'orderId': orderId,
          'operator': data['operator'],
          'operatorCode': data['code'],
          'operatorReference': data['operator_reference'],
          'message': _getStatusMessage(data['status']?.toString().toLowerCase() ?? 'unknown'),
          'isCompleted': _isTransactionCompleted(data['status']?.toString().toLowerCase() ?? 'unknown'),
        };
      } else {
        print('❌ Erreur vérification: ${response.statusCode} - ${response.body}');
        throw Exception('Erreur lors de la vérification: ${response.body}');
      }
    } catch (e) {
      print('❌ Erreur vérification Campay: $e');
      throw Exception('Erreur vérification Campay: $e');
    }
  }

  Future<Map<String, dynamic>> processWebhook({
    required Map<String, dynamic> webhookData,
    required String webhookSignature,
  }) async {
    try {
      // Vérifier la signature du webhook
      if (!_verifyWebhookSignature(webhookData, webhookSignature)) {
        throw Exception('Signature webhook invalide');
      }
      
      final reference = webhookData['reference'];
      final status = webhookData['status'];
      final amount = webhookData['amount'];
      
      print('📨 Webhook reçu: $reference - $status - $amount');
      
      return {
        'success': true,
        'reference': reference,
        'status': status,
        'amount': amount,
        'message': 'Webhook traité avec succès',
      };
    } catch (e) {
      print('❌ Erreur webhook: $e');
      throw Exception('Erreur webhook: $e');
    }
  }

  /// Obtient le solde de l'application Campay
  Future<Map<String, dynamic>> getApplicationBalance() async {
    try {
      print('🚀 CAMPAY SERVICE - Récupération du solde de l\'application');
      
      if (!CampayConfig.isConfigured) {
        print('❌ Configuration Campay manquante !');
        throw Exception('Configuration Campay manquante. Veuillez configurer votre clé API.');
      }
      
      print('✅ Configuration Campay OK');
      
      // Utiliser l'endpoint /balance/ pour récupérer le solde
      final url = '${CampayConfig.getEnvironmentUrl()}/balance/';
      print('🌐 URL: $url');
      
      // Headers avec l'autorisation
      final headers = {
        'Authorization': 'Token ${CampayConfig.apiKey}',
        'Content-Type': 'application/json',
      };
      
      print('📋 Headers: $headers');
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );
      
      print('📡 Réponse Campay: ${response.statusCode}');
      print('📄 Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Solde récupéré avec succès: $data');
        
        return {
          'success': true,
          'totalBalance': data['total_balance']?.toDouble() ?? 0.0,
          'mtnBalance': data['mtn_balance']?.toDouble() ?? 0.0,
          'orangeBalance': data['orange_balance']?.toDouble() ?? 0.0,
          'currency': data['currency'] ?? 'XAF',
          'message': 'Solde récupéré avec succès',
        };
      } else {
        print('❌ Erreur Campay: ${response.statusCode} - ${response.body}');
        throw Exception('Erreur lors de la récupération du solde: ${response.body}');
      }
    } catch (e) {
      print('❌ Erreur service Campay: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      throw Exception('Erreur service Campay: $e');
    }
  }

  // Méthodes utilitaires
  String _getStatusMessage(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Transaction en attente de confirmation';
      case 'successful':
        return 'Transaction réussie !';
      case 'failed':
        return 'Transaction échouée';
      case 'cancelled':
        return 'Transaction annulée';
      default:
        return 'Statut: $status';
    }
  }

  /// Vérifie si une transaction est terminée (succès ou échec)
  bool _isTransactionCompleted(String status) {
    return status.toLowerCase() == 'successful' || 
           status.toLowerCase() == 'failed' || 
           status.toLowerCase() == 'cancelled';
  }

  bool _verifyWebhookSignature(Map<String, dynamic> data, String signature) {
    // Vérification basique de la signature webhook
    // En production, implémenter une vérification cryptographique
    return signature.isNotEmpty && CampayConfig.webhookKey.isNotEmpty;
  }

  List<String> getAvailablePaymentMethods() {
    return CampayConfig.supportedMethods;
  }

  bool get isConfigured => CampayConfig.isConfigured;
  bool get canMakeRealTransactions => CampayConfig.canMakeRealTransactions;
  
  // Nouvelle méthode pour obtenir les informations de l'application
  Map<String, String> getAppInfo() {
    return {
      'appId': CampayConfig.appId,
      'appUsername': CampayConfig.appUsername,
      'environment': CampayConfig.environment,
      'currency': CampayConfig.currency,
      'countryCode': CampayConfig.countryCode,
    };
  }
}
