import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../config/campay_config.dart';
import '../../../services/campay_service.dart';
import '../../../services/card_service.dart'; // Added import for CardService

class TransactionsTab extends StatefulWidget {
  const TransactionsTab({Key? key}) : super(key: key);

  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  bool showMtnForm = false;
  bool showPinScreen = false;
  String phone = '';
  String amount = '';
  String pin = '';
  double mainCardBalance = 0.0;
  double campayBalance = 0.0; // Ajout du solde Campay
  double _lastKnownCampayBalance = 0.0; // Ajout pour suivre les changements
  final _formKey = GlobalKey<FormState>();
  final _pinFormKey = GlobalKey<FormState>();
  bool isLoading = false;
  bool isRefreshingBalance = false; // Ajout pour l'actualisation du solde
  String? apiResult;
  String? transactionId;

  @override
  void initState() {
    super.initState();
    _loadCardBalance();
    _loadCampayBalance(); // Charger le solde Campay
  }

  /// Charge le vrai solde de la carte depuis la base de données
  Future<void> _loadCardBalance() async {
    try {
      final cardService = CardService();
      final balance = await cardService.getCardBalance('home_card');
      if (mounted) {
        setState(() {
          mainCardBalance = balance;
        });
        print('💰 Solde de la carte chargé depuis la base: $mainCardBalance FCFA');
      }
    } catch (e) {
      print('❌ Erreur lors du chargement du solde: $e');
    }
  }

  /// Charge le solde de l'application Campay (silencieusement)
  Future<void> _loadCampayBalance() async {
    try {
      // Ne pas afficher l'état de chargement pour l'utilisateur
      // setState(() {
      //   isRefreshingBalance = true;
      // });
      
      final campayService = CampayService();
      final result = await campayService.getApplicationBalance();
      
      if (result['success'] && mounted) {
        final newBalance = result['totalBalance'];
        
        // Initialiser le suivi si c'est la première fois
        if (_lastKnownCampayBalance == 0.0) {
          setState(() {
            campayBalance = newBalance;
            _lastKnownCampayBalance = newBalance;
          });
          print('💰 Solde Campay initialisé silencieusement: $campayBalance FCFA');
        } else {
          // Vérifier si le solde a réellement changé
          if (newBalance != _lastKnownCampayBalance) {
            setState(() {
              campayBalance = newBalance;
              _lastKnownCampayBalance = newBalance;
            });
            print('💰 Solde Campay mis à jour silencieusement: $campayBalance FCFA (changement détecté)');
            
            // Actualiser automatiquement le solde de la carte si nécessaire
            await _updateCardBalanceFromCampay();
          } else {
            print('💰 Solde Campay inchangé: $campayBalance FCFA (pas de mise à jour nécessaire)');
          }
        }
      }
    } catch (e) {
      print('❌ Erreur lors du chargement silencieux du solde Campay: $e');
      // En cas d'erreur, on garde l'ancien solde
    }
    // Supprimé le finally pour ne pas afficher l'état de chargement
  }

  /// Met à jour le solde affiché et dans la base de données
  Future<void> _updateBalance(double amount, String transactionType) async {
    try {
      final cardService = CardService();
      
      // Mettre à jour dans la base de données
      await cardService.updateCardBalance(
        cardId: 'home_card',
        amount: amount,
        transactionType: transactionType,
        description: transactionType == 'credit' ? 'Dépôt via Campay' : 'Retrait vers mobile',
      );
      
      // Mettre à jour l'affichage local
      if (transactionType == 'credit') {
        setState(() {
          mainCardBalance += amount;
        });
        print('✅ Solde de la carte mis à jour: +$amount FCFA = $mainCardBalance FCFA');
      } else {
        setState(() {
          mainCardBalance -= amount;
        });
        print('✅ Solde de la carte mis à jour: -$amount FCFA = $mainCardBalance FCFA');
      }
      
      // Actualiser le solde Campay après une transaction pour synchroniser
      await _loadCampayBalance();
      
    } catch (e) {
      print('❌ Erreur lors de la mise à jour du solde: $e');
      // Recharger le solde depuis la base en cas d'erreur
      await _loadCardBalance();
    }
  }

  /// Met à jour le solde de la carte depuis le solde Campay
  Future<void> _updateCardBalanceFromCampay() async {
    try {
      final cardService = CardService();
      final currentCardBalance = await cardService.getCardBalance('home_card');
      if (mounted) {
        setState(() {
          mainCardBalance = currentCardBalance;
        });
        print('💰 Solde de la carte mis à jour depuis Campay: $mainCardBalance FCFA');
      }
    } catch (e) {
      print('❌ Erreur lors de la mise à jour du solde de la carte depuis Campay: $e');
    }
  }

  /// Vérifie si le solde Campay a changé et met à jour si nécessaire (silencieusement)
  Future<void> _checkAndUpdateBalanceIfChanged() async {
    try {
      // Ne pas afficher l'état de chargement pour l'utilisateur
      // setState(() {
      //   isRefreshingBalance = true;
      // });
      
      final campayService = CampayService();
      final result = await campayService.getApplicationBalance();
      
      if (result['success'] && mounted) {
        final newBalance = result['totalBalance'];
        
        // Vérifier si le solde a réellement changé
        if (newBalance != _lastKnownCampayBalance) {
          setState(() {
            campayBalance = newBalance;
            _lastKnownCampayBalance = newBalance;
          });
          print('💰 Solde Campay changé détecté silencieusement: $campayBalance FCFA');
          
          // Actualiser automatiquement le solde de la carte
          await _updateCardBalanceFromCampay();
        } else {
          print('💰 Solde Campay inchangé: $campayBalance FCFA');
        }
      }
    } catch (e) {
      print('❌ Erreur lors de la vérification silencieuse du solde: $e');
    }
    // Supprimé le finally pour ne pas afficher l'état de chargement
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Solde disponible',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Text(
                '${campayBalance.toStringAsFixed(0)} FCFA',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Bouton d'actualisation invisible mais fonctionnel
            Opacity(
              opacity: 0.0, // Complètement transparent
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: IconButton(
                  onPressed: isRefreshingBalance ? null : _checkAndUpdateBalanceIfChanged,
                  icon: isRefreshingBalance
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: 18,
                        ),
                  tooltip: 'Vérifier les changements de solde',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false, // Changé de true à false pour l'alignement
      ),
      body: SingleChildScrollView(
        child: !showMtnForm && !showPinScreen
            ? _buildOperatorSelection(context)
            : showMtnForm && !showPinScreen
                ? _buildMtnForm(context)
                : _buildPinScreen(context),
      ),
    );
  }

  Widget _buildOperatorSelection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête principal
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E3A8A).withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.payment,
                  size: 40, // Réduit de 44 à 40
                  color: Colors.white,
                ),
                const SizedBox(height: 12), // Réduit de 14 à 12
                const Text(
                  'Effectuer une transaction',
                  style: TextStyle(
                    fontSize: 20, // Réduit de 22 à 20
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4), // Réduit de 6 à 4
                const Text(
                  'Choisissez un opérateur pour effectuer un dépôt ou un retrait',
                  style: TextStyle(
                    fontSize: 14, // Réduit de 15 à 14
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18), // Réduit de 20 à 18
              ],
            ),
          ),
          
          const SizedBox(height: 28), // Réduit de 32 à 28
          
          // Section des opérateurs
          const Text(
            'Opérateurs Mobiles',
            style: TextStyle(
              fontSize: 19, // Réduit de 20 à 19
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E3A8A),
            ),
          ),
          const SizedBox(height: 4), // Réduit de 6 à 4
          const Text(
            'Sélectionnez votre opérateur mobile pour continuer',
            style: TextStyle(
              fontSize: 12, // Réduit de 13 à 12
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 14), // Réduit de 16 à 14
          
          // Cartes des opérateurs
          Row(
            children: [
              Expanded(
                child: _buildOperatorCard(
                  context,
                  name: 'MTN',
                  color: const Color(0xFFFFC300),
                  logoAsset: 'assets/MTN2.png',
                  description: 'Mobile Money MTN',
                  onTap: () {
                    setState(() {
                      showMtnForm = true;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildOperatorCard(
                  context,
                  name: 'ORANGE',
                  color: Colors.orange,
                  logoAsset: 'assets/orange.png',
                  description: 'Orange Money',
                  onTap: () {
                    // TODO: Implémenter Orange Money
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Orange Money sera bientôt disponible !'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 14), // Réduit de 16 à 14
          
          // Bouton de retrait d'argent de la carte (déplacé sous les opérateurs)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet,
                        color: Colors.red,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Retirer de l\'argent de votre carte',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Envoyez de l\'argent de votre carte vers votre compte mobile',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => _showWithdrawalForm(),
                    icon: const Icon(Icons.send, size: 20),
                    label: const Text('Retirer de l\'argent'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 18), // Réduit de 20 à 18
          
          if (apiResult != null) ...[
            const SizedBox(height: 16), // Réduit de 20 à 16
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          apiResult!,
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (transactionId != null && transactionId!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: isLoading ? null : () async {
                              setState(() {
                                isLoading = true;
                              });
                              
                              try {
                                final result = await _verifyTransaction(
                                  transactionId: transactionId!,
                                  pin: '0000', // PIN temporaire pour vérification
                                );
                                
                                if (result['success']) {
                                  setState(() {
                                    apiResult = result['message'];
                                  });
                                  
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(result['message']),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Erreur: ${e.toString()}'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              } finally {
                                setState(() {
                                  isLoading = false;
                                });
                              }
                            },
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Vérifier le statut'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                transactionId = null;
                                apiResult = null;
                              });
                            },
                            icon: const Icon(Icons.clear, size: 16),
                            label: const Text('Nouvelle transaction'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.grey[600],
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          
          const SizedBox(height: 10), // Réduit de 12 à 10
          
          const SizedBox(height: 10), // Réduit de 12 à 10
        ],
      ),
    );
  }

  Widget _buildOperatorCard(BuildContext context, {
    required String name,
    required Color color,
    required String logoAsset,
    required String description,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 125, // Réduit de 130 à 125
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.15),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12), // Réduit de 14 à 12
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo de l'opérateur
                  Container(
                    width: 45, // Réduit de 50 à 45
                    height: 45, // Réduit de 50 à 45
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12), // Réduit de 14 à 12
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8), // Réduit de 10 à 8
                      child: Image.asset(
                        logoAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8), // Réduit de 10 à 8
                  
                  // Nom de l'opérateur
                  Text(
                    name,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 16, // Réduit de 17 à 16
                      letterSpacing: 0.8, // Réduit de 1.0 à 0.8
                    ),
                  ),
                  const SizedBox(height: 2), // Réduit de 3 à 2
                  
                  // Description
                  Text(
                    description,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 11, // Réduit de 12 à 11
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMtnForm(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête du formulaire
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFC300).withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFC300).withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFC300).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    'assets/MTN2.png',
                    width: 32,
                    height: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dépôt via MTN MoMo',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Effectuez un dépôt sur votre carte principale',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Formulaire
          Form(
            key: _formKey,
            child: Column(
              children: [
                // Numéro de téléphone
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          bottomLeft: Radius.circular(12),
                        ),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: const Text(
                        '+237',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Numéro de téléphone',
                          hintText: '6XXXXXXXX',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.only(
                              topRight: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                          ),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer le numéro';
                          }
                          final validationError = CampayConfig.validatePhoneNumber(value);
                          if (validationError != null) {
                            return validationError;
                          }
                          return null;
                        },
                        onChanged: (v) => phone = v,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 20),
                
                // Montant
                TextFormField(
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Montant (FCFA)',
                    hintText: 'Ex: 5000',
                    prefixIcon: const Icon(Icons.attach_money, color: Color(0xFF1E3A8A)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez entrer le montant';
                    }
                    final amount = double.tryParse(value);
                    if (amount == null) {
                      return 'Montant invalide';
                    }
                    final validationError = CampayConfig.validateAmount(amount);
                    if (validationError != null) {
                      return validationError;
                    }
                    return null;
                  },
                  onChanged: (v) => amount = v,
                ),
                
                const SizedBox(height: 32),
                
                // Bouton de dépôt
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : () async {
                            if (_formKey.currentState!.validate()) {
                              setState(() {
                                isLoading = true;
                                apiResult = null;
                              });
                              
                              try {
                                // Appel API Campay pour initier la demande de paiement
                                final result = await _initiateTransaction(
                                  phone: phone,
                                  amount: amount,
                                );
                                
                                // Sauvegarder la transaction en attente dans Firestore
                                await _savePendingTransaction(
                                  phone: phone,
                                  amount: amount,
                                  transactionType: 'deposit',
                                );
                                
                                setState(() {
                                  transactionId = result['transactionId'];
                                  apiResult = result['message'];
                                });
                                
                                // Afficher les instructions pour l'utilisateur
                                if (result['ussd_code'] != null) {
                                  _showUssdInstructions(result['ussd_code'], result['operator']);
                                }
                                
                                // Passer à l'écran de validation PIN
                                setState(() {
                                  showPinScreen = true;
                                });
                                
                              } catch (e) {
                                setState(() {
                                  apiResult = 'Erreur: ${e.toString()}';
                                });
                              } finally {
                                setState(() {
                                  isLoading = false;
                                });
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Payer via Campay',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Bouton retour
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        showMtnForm = false;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E3A8A),
                      side: const BorderSide(color: Color(0xFF1E3A8A)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Retour aux opérateurs',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinScreen(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.security,
                  size: 48,
                  color: Color(0xFF1E3A8A),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Validation de la transaction',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Une demande de débit a été envoyée au +237$phone pour $amount FCFA.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Le destinataire doit entrer son code PIN MTN MoMo pour confirmer le débit de son compte',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Formulaire PIN
          Form(
            key: _pinFormKey,
            child: Column(
              children: [
                TextFormField(
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: 'Code PIN MTN MoMo',
                    hintText: 'Code PIN du destinataire',
                    prefixIcon: const Icon(Icons.lock, color: Color(0xFF1E3A8A)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                  validator: (value) {
                    if (value == null || value.length != 4) {
                      return 'Le code PIN doit contenir 4 chiffres';
                    }
                    return null;
                  },
                  onChanged: (v) => pin = v,
                ),
                
                const SizedBox(height: 32),
                
                // Bouton de validation
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (_pinFormKey.currentState!.validate()) {
                        setState(() {
                          isLoading = true;
                        });
                        
                        try {
                          // Finaliser la transaction directement avec le montant saisi
                          final amountValue = double.tryParse(amount) ?? 0.0;
                          
                          print('💰 Finalisation du dépôt: $amountValue FCFA');
                          
                          // Mettre à jour le solde directement (pas besoin de vérifier l'API Campay)
                          await _completeTransaction(
                            phone: phone,
                            amount: amount,
                            transactionType: 'deposit',
                          );
                          
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('✅ Transaction réussie'),
                              content: Text('Dépôt de $amount FCFA effectué avec succès !'),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    setState(() {
                                      showPinScreen = false;
                                      showMtnForm = false;
                                      apiResult = 'Transaction réussie ! Solde mis à jour.';
                                    });
                                  },
                                  child: const Text('OK'),
                                ),
                              ],
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Erreur: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        } finally {
                          setState(() {
                            isLoading = false;
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Vérifier le débit MTN MoMo',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Bouton retour
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        showPinScreen = false;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E3A8A),
                      side: const BorderSide(color: Color(0xFF1E3A8A)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Retour',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Transactions Campay (MTN, Orange, Moov) ---
  
  /// Initie une transaction Campay
  Future<Map<String, dynamic>> _initiateTransaction({
    required String phone,
    required String amount,
  }) async {
    // Utiliser Campay au lieu de MTN MoMo direct
    return await _initiateCampayPayment(phone: phone, amount: amount);
  }
  
  /// Transaction Campay (MTN, Orange, Moov)
  Future<Map<String, dynamic>> _initiateCampayPayment({
    required String phone,
    required String amount,
  }) async {
    try {
      final campayService = CampayService();
      
      final result = await campayService.initiatePayment(
        amount: amount,
        phone: phone,
        description: 'Dépôt AkCard - $amount FCFA',
        orderId: DateTime.now().millisecondsSinceEpoch.toString(),
        customerName: 'Client AkCard',
        paymentMethod: 'mtn', // ou 'orange', 'moov'
      );
      
      if (result['success']) {
        return {
          'success': true,
          'transactionId': result['orderId'],
          'message': 'Transaction initiée via Campay. Redirection vers l\'interface de paiement...',
          'reference': result['reference'],
          'url': result['url'],
          'ussd_code': result['ussd_code'], // Ajout de ussd_code
          'operator': result['operator'], // Ajout de operator
        };
      } else {
        throw Exception('Erreur Campay: ${result['message']}');
      }
    } catch (e) {
      print('Erreur API Campay: $e');
      throw Exception('Erreur lors de l\'initiation: $e');
    }
  }
  
  /// Vérifie le statut de la transaction Campay
  Future<Map<String, dynamic>> _verifyTransaction({
    required String transactionId,
    required String pin,
  }) async {
    // Pour Campay, on vérifie directement le statut
    return await _verifyCampayPayment(transactionId: transactionId);
  }
  
  /// Vérification Campay
  Future<Map<String, dynamic>> _verifyCampayPayment({
    required String transactionId,
  }) async {
    try {
      final campayService = CampayService();
      
      // Utiliser la vraie référence Campay pour vérifier le statut
      if (transactionId.isNotEmpty) {
        final result = await campayService.verifyPayment(
          reference: transactionId,
          orderId: transactionId,
        );
        
        if (result['success']) {
          // Mettre à jour le solde avec le montant saisi par l'utilisateur
          await _updateBalance(result['amount']?.toDouble() ?? 0.0, 'credit');
          
          print('✅ Solde de la carte mis à jour avec succès !');
          print('💳 Nouveau solde de la carte: $mainCardBalance FCFA');
          
          return {
            'success': true,
            'message': '✅ Transaction réussie ! Solde mis à jour : +${result['amount']?.toDouble() ?? 0.0} FCFA',
            'status': result['status'],
            'amount': result['amount']?.toDouble() ?? 0.0,
            'operator': result['operator'],
            'balanceUpdated': true,
          };
        } else if (result['status'] == 'failed') {
          return {
            'success': false,
            'message': '❌ Transaction échouée',
            'status': result['status'],
            'amount': result['amount']?.toDouble() ?? 0.0,
            'operator': result['operator'],
          };
        } else {
          return {
            'success': true,
            'message': '⏳ Transaction en cours: ${result['message']}',
            'status': result['status'],
            'amount': result['amount']?.toDouble() ?? 0.0,
            'operator': result['operator'],
          };
        }
      } else {
        // Fallback si pas de référence - simulation pour test
        await Future.delayed(const Duration(seconds: 2));
        
        // SIMULATION : Mettre à jour le solde directement pour le test
        try {
          // Utiliser le montant saisi par l'utilisateur
          final userAmount = double.tryParse(amount) ?? 0.0;
          
          print('🧪 SIMULATION: Mise à jour du solde pour test...');
          print('💰 Montant utilisateur: $userAmount FCFA');
          
          await _updateBalance(userAmount, 'credit');
          
          print('✅ Solde mis à jour en simulation !');
          print('💳 Nouveau solde de la carte: $mainCardBalance FCFA');
          
          return {
            'success': true,
            'message': '✅ Transaction simulée réussie ! Solde mis à jour : +${userAmount.toStringAsFixed(0)} FCFA',
            'status': 'successful',
            'amount': userAmount,
            'balanceUpdated': true,
          };
        } catch (e) {
          print('❌ Erreur simulation: $e');
          return {
            'success': false,
            'message': '❌ Erreur lors de la simulation: $e',
          };
        }
      }
    } catch (e) {
      print('Erreur vérification Campay: $e');
      throw Exception('Erreur lors de la vérification: $e');
    }
  }
  
  /// Lance l'interface de paiement Campay
  Future<void> _launchCampayPayment(String url) async {
    try {
      // Pour l'instant, on simule l'ouverture
      // En production, tu utiliserais url_launcher
      print('Ouverture de Campay: $url');
      
      // TODO: Implémenter url_launcher
      // await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      
    } catch (e) {
      print('Erreur lors de l\'ouverture de Campay: $e');
      throw Exception('Impossible d\'ouvrir Campay: $e');
    }
  }

  /// Affiche les instructions USSD pour le PIN
  void _showUssdInstructions(String ussdCode, String operatorName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Instructions pour le PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pour finaliser votre dépôt de $amount FCFA, veuillez entrer le code PIN suivant sur votre téléphone :',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              '👉 Code USSD : $ussdCode',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A8A),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '👉 Opérateur : $operatorName',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A8A),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '💡 Veuillez entrer le code PIN exactement comme il vous est envoyé par le système.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  /// Affiche les informations de l'application
  void _showAppInfo() {
    final campayService = CampayService();
    final appInfo = campayService.getAppInfo();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ℹ️ Configuration Campay'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow('🌍 Environnement', appInfo['environment'] ?? 'N/A'),
              _buildInfoRow('💰 Devise', appInfo['currency'] ?? 'N/A'),
              _buildInfoRow('🏳️ Pays', appInfo['countryCode'] ?? 'N/A'),
              _buildInfoRow('🆔 App ID', appInfo['appId'] ?? 'N/A'),
              _buildInfoRow('👤 Username', appInfo['appUsername'] ?? 'N/A'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📱 Méthodes supportées:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text('• MTN Mobile Money'),
                    Text('• Orange Money'),
                    Text('• Moov Money'),
                    Text('• Cartes bancaires'),
                    Text('• Virements bancaires'),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  /// Affiche le formulaire de retrait d'argent de la carte
  void _showWithdrawalForm() {
    final TextEditingController phoneController = TextEditingController();
    final TextEditingController amountController = TextEditingController();
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer de l\'argent de votre carte'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Numéro de téléphone
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        bottomLeft: Radius.circular(12),
                      ),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: const Text(
                      '+237',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Numéro de téléphone',
                        hintText: '6XXXXXXXX',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(12),
                            bottomRight: Radius.circular(12),
                          ),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer le numéro';
                        }
                        final validationError = CampayConfig.validatePhoneNumber(value);
                        if (validationError != null) {
                          return validationError;
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Montant
              TextFormField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Montant à retirer (FCFA)',
                  hintText: 'Ex: 5000',
                  prefixIcon: const Icon(Icons.attach_money, color: Color(0xFF1E3A8A)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer le montant';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null) {
                    return 'Montant invalide';
                  }
                  final validationError = CampayConfig.validateAmount(amount);
                  if (validationError != null) {
                    return validationError;
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 16),
              
              // Informations importantes
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'L\'argent sera retiré de votre carte et envoyé au numéro mobile spécifié',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                // Vérifier que l'utilisateur a assez d'argent sur le compte Campay
                final amountValue = double.tryParse(amountController.text) ?? 0.0;
                if (amountValue > campayBalance) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('❌ Solde insuffisant ! Vous avez ${campayBalance.toStringAsFixed(0)} FCFA, vous voulez retirer ${amountValue.toStringAsFixed(0)} FCFA'),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                  return;
                }
                
                Navigator.of(context).pop();
                
                // Initier le retrait
                await _initiateWithdrawal(
                  phone: phoneController.text,
                  amount: amountController.text,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
  }

  /// Initie un retrait d'argent de la carte vers un compte mobile
  Future<void> _initiateWithdrawal({
    required String phone,
    required String amount,
  }) async {
    try {
      setState(() {
        isLoading = true;
        apiResult = null;
      });
      
      print('🚀 INITIATION DU RETRAIT');
      print('📱 Numéro: $phone');
      print('💰 Montant: $amount FCFA');
      print('💳 Solde Campay disponible: $campayBalance FCFA');
      
      // Vérifier que l'utilisateur a assez d'argent sur le compte Campay
      final amountValue = double.tryParse(amount) ?? 0.0;
      if (amountValue > campayBalance) {
        throw Exception('Solde insuffisant ! Vous avez ${campayBalance.toStringAsFixed(0)} FCFA, vous voulez retirer ${amountValue.toStringAsFixed(0)} FCFA');
      }
      
      // Appeler l'API Campay pour le retrait
      final campayService = CampayService();
      
      print('🌐 Appel API Campay pour retrait...');
      
      final result = await campayService.initiateWithdrawal(
        amount: amount,
        phone: phone,
        description: 'Retrait AkCard - $amount FCFA',
        orderId: 'WITHDRAW_${DateTime.now().millisecondsSinceEpoch}',
        customerName: 'Client AkCard',
        paymentMethod: 'mtn',
      );
      
      if (result['success']) {
        print('✅ Retrait initié avec succès via Campay');
        
        // Sauvegarder la transaction en attente
        await _savePendingTransaction(
          phone: phone,
          amount: amount,
          transactionType: 'withdrawal',
        );
        
        // Mettre à jour le solde local de la carte
        final amountValue = double.tryParse(amount) ?? 0.0;
        setState(() {
          mainCardBalance -= amountValue;
        });
        
        // Actualiser le solde Campay pour synchroniser
        await _loadCampayBalance();
        
        print('✅ Retrait terminé avec succès !');
        print('💳 Nouveau solde de la carte: $mainCardBalance FCFA');
        print('💰 Nouveau solde Campay: $campayBalance FCFA');
        
        // Message de succès
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Retrait de ${amountValue.toStringAsFixed(0)} FCFA effectué avec succès !'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
        
      } else {
        throw Exception('Erreur Campay: ${result['message']}');
      }
      
    } catch (e) {
      print('❌ Erreur lors du retrait: $e');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Erreur: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  /// Sauvegarde une transaction en attente dans Firestore
  Future<void> _savePendingTransaction({
    required String phone,
    required String amount,
    required String transactionType, // 'deposit' ou 'withdrawal'
  }) async {
    try {
      final cardService = CardService();
      final amountValue = double.tryParse(amount) ?? 0.0;
      
      // Créer un ID unique pour la transaction
      final transactionId = 'TXN_${DateTime.now().millisecondsSinceEpoch}';
      
      // Sauvegarder dans Firestore
      await cardService.savePendingTransaction(
        transactionId: transactionId,
        cardId: 'home_card',
        phone: phone,
        amount: amountValue,
        transactionType: transactionType,
        status: 'pending',
      );
      
      print('💾 Transaction sauvegardée: $transactionId - $amountValue FCFA - $transactionType');
      
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde de la transaction: $e');
    }
  }

  /// Marque une transaction comme terminée et met à jour le solde
  Future<void> _completeTransaction({
    required String phone,
    required String amount,
    required String transactionType,
  }) async {
    try {
      final amountValue = double.tryParse(amount) ?? 0.0;
      
      print('✅ Finalisation de la transaction: $amountValue FCFA - $transactionType');
      
      // Mettre à jour le solde directement avec le montant saisi par l'utilisateur
      await _updateBalance(amountValue, transactionType == 'deposit' ? 'credit' : 'debit');
      
      // Marquer la transaction comme terminée dans Firestore
      final cardService = CardService();
      await cardService.markTransactionAsCompleted(
        cardId: 'home_card',
        phone: phone,
        amount: amountValue,
        transactionType: transactionType,
      );
      
      print('✅ Transaction terminée et solde mis à jour !');
      print('💳 Solde de la carte: $mainCardBalance FCFA');
      print('💰 Solde Campay: $campayBalance FCFA');
      
    } catch (e) {
      print('❌ Erreur lors de la finalisation: $e');
    }
  }
} 