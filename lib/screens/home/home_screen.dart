import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../services/card_service.dart';
import '../../services/campay_service.dart'; // Ajout du service Campay
import 'widgets/flippable_card_widget.dart';
import 'widgets/transaction_widget.dart';
import '../cards/create_card_screen.dart';
import '../profile/profile_screen.dart';
import 'widgets/free_card_widget.dart';
import '../cards/generate_pin_screen.dart';
import 'widgets/transactions_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String? _userId;
  Map<String, dynamic>? _userProfile;
  double _campayBalance = 0.0; // Ajout du solde Campay

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadCampayBalance(); // Charger le solde Campay
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Recharger les données quand les dépendances changent (ex: reconnexion)
    _loadUserData();
    _loadCampayBalance(); // Recharger le solde Campay
  }

  /// Charge le solde de l'application Campay
  Future<void> _loadCampayBalance() async {
    try {
      final campayService = CampayService();
      final result = await campayService.getApplicationBalance();
      
      if (result['success'] && mounted) {
        setState(() {
          _campayBalance = result['totalBalance'];
        });
        print('💰 Solde Campay chargé dans le Home: $_campayBalance FCFA');
      }
    } catch (e) {
      print('❌ Erreur lors du chargement du solde Campay dans le Home: $e');
      // En cas d'erreur, on garde 0.0
    }
  }

  /// Méthode publique pour actualiser le solde depuis les autres écrans
  Future<void> refreshCampayBalance() async {
    await _loadCampayBalance();
  }

  Future<void> _loadUserData() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    
    // Vérifier si l'utilisateur est connecté
    if (authService.isUserLoggedIn) {
      final currentUserId = authService.currentUserId;
      final currentUser = authService.currentUser;
      
      // Mettre à jour l'état seulement si les données ont changé
      if (_userId != currentUserId || _userProfile != currentUser) {
      setState(() {
          _userId = currentUserId;
          _userProfile = currentUser;
      });
      }
      
      // Si on n'a pas encore le profil complet, le charger
      if (_userId != null && _userProfile == null) {
        final profile = await authService.getUserProfile(_userId!);
        if (mounted) {
        setState(() {
          _userProfile = profile;
        });
        }
      }
    } else {
      // Si pas connecté, rediriger vers la connexion
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF1E3A8A),
              child: Text(
                _userProfile?['fullName']?.substring(0, 1).toUpperCase() ?? 'U',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF1E3A8A)),
            onPressed: () {
              _loadUserData();
              _loadCampayBalance(); // Recharger aussi le solde Campay
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Données rechargées'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            tooltip: 'Recharger',
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF1E3A8A)),
            onPressed: () {
              // TODO: Implémenter les notifications
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notifications'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            tooltip: 'Notifications',
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Color(0xFF1E3A8A)),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            },
            tooltip: 'Profil',
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF1E3A8A),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Accueil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.credit_card),
            label: 'Mes cartes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.security),
            label: 'Sécurité',
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildHomeTab();
      case 1:
        return _buildCardsTab();
      case 2:
        return _buildTransactionsTab();
      case 3:
        return _buildSecurityTab();
      default:
        return _buildHomeTab();
    }
  }

  Widget _buildHomeTab() {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec informations utilisateur
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec bouton de rafraîchissement
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Carte principale',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      // Bouton de rafraîchissement du solde
                      IconButton(
                        onPressed: _loadCampayBalance,
                        icon: Icon(
                          Icons.refresh,
                          color: Colors.blue[600],
                          size: 20,
                        ),
                        tooltip: 'Actualiser le solde',
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Carte interactive VISA sans hauteur fixe
                  Center(
                    child: FlippableCardWidget(
                      cardNumber: '4000123456789012',
                      cardHolderName: _userProfile?['fullName'] ?? 'Titulaire',
                      expiryDate: '12/25',
                      cvv: '123',
                      balance: _campayBalance, // Utiliser le solde Campay au lieu de totalSpent
                      currency: 'XAF', // Changer en FCFA
                      creationDate: DateTime.now().subtract(const Duration(days: 7)), // Carte créée il y a 7 jours
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Indicateur de jours restants de validité
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.blue.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          color: Colors.blue[700],
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Carte gratuite - Validité restante',
                                style: TextStyle(
                                  color: Colors.blue[700],
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                            Text(
                                '7 jours restants sur 14 jours de validité',
                              style: TextStyle(
                                  color: Colors.blue[600],
                                  fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue[700],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '7 jours',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Section actions rapides
          const Text(
            'Actions rapides',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          Row(
            children: [
              Expanded(
                child: _buildActionCard(
                  'Nouvelle carte',
                  Icons.add_card,
                  Colors.blue,
                  () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const CreateCardScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildActionCard(
                  'Bloquer carte',
                  Icons.block,
                  Colors.orange,
                  () {
                    // TODO: Implémenter le blocage de carte
                  },
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Section dernières transactions
          const Text(
            'Dernières transactions',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          if (_userId != null)
            StreamBuilder(
              stream: Provider.of<CardService>(context, listen: false)
                  .getPendingTransactions(_userId!),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                  return Column(
                    children: snapshot.data!.docs.take(3).map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return TransactionWidget(
                        transactionId: doc.id,
                        merchantName: data['merchant'] ?? 'Marchand inconnu',
                        amount: data['amount']?.toDouble() ?? 0.0,
                        currency: data['currency'] ?? 'EUR',
                        status: data['status'] ?? 'pending',
                        date: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
                        onConfirm: () {
                          // TODO: Implémenter la confirmation
                        },
                        onReject: () {
                          // TODO: Implémenter le rejet
                        },
                      );
                    }).toList(),
                  );
                } else {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Aucune transaction en attente',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCardsTab() {
    if (_userId == null) {
      print('_buildCardsTab: userId est null');
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
              Icons.error_outline,
                    size: 64,
              color: Colors.red,
                  ),
                  SizedBox(height: 16),
                  Text(
              'Utilisateur non connecté',
                    style: TextStyle(
                      fontSize: 18,
                color: Colors.red,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
              'Veuillez vous connecter pour voir vos cartes',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

    print('_buildCardsTab: userId = $_userId');
    print('_buildCardsTab: userProfile = $_userProfile');

    return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre principal
          const Text(
            '💳 Mes Cartes',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E3A8A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Gérez vos cartes virtuelles et sécurisez-les avec un code PIN',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 24),

          // Carte principale (celle du home) dans un grand card
          Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre de la section
                  Row(
                    children: [
                      Icon(
                        Icons.credit_card,
                        color: const Color(0xFF1E3A8A),
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Carte Principale',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Remplacer la carte principale statique par un StreamBuilder sur la carte gratuite
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance.collection('cards').doc('home_card').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || !snapshot.data!.exists) {
                        return const Center(child: Text('Carte gratuite non trouvée'));
                      }
                      final data = snapshot.data!.data() as Map<String, dynamic>;
                      return FreeCardWidget(
                        cardId: data['cardId'] ?? 'home_card',
                        cardNumber: data['cardNumber'] ?? '4000123456789012',
                        expiryDate: data['expiryDate'] ?? '12/25',
                        cardHolderName: data['cardHolderName'] ?? (_userProfile?['fullName'] ?? 'Titulaire'),
                        hasPin: data['hasPin'] == true,
                        onGeneratePin: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => GeneratePinScreen(
                                cardId: data['cardId'] ?? 'home_card',
                                cardNumber: data['cardNumber'] ?? '4000123456789012',
                              ),
                            ),
                          );
                        },
                        onViewDetails: () {},
                        onReturnToCards: () {
                          if (mounted) {
                            setState(() {
                              _currentIndex = 1;
                            });
                          }
                        },
                      );
                    },
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Informations de la carte
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Titulaire',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              _userProfile?['fullName'] ?? 'Titulaire',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Expire',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const Text(
                              '12/25',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Boutons d'action
                  Row(
                    children: [
                      // Bouton "Visualiser"
                      // SUPPRIMÉ pour carte gratuite ...
                      // const SizedBox(width: 12),
                      // Bouton "Générer un code PIN"
                      // SUPPRIMÉ pour carte gratuite ...
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Message informatif pour les nouvelles cartes
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16), // Réduit de 20 à 16
              child: Column(
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    size: 32, // Réduit de 48 à 32
                    color: Colors.blue[400],
                  ),
                  const SizedBox(height: 12), // Réduit de 16 à 12
                  const Text(
                    'Créer une nouvelle carte',
                    style: TextStyle(
                      fontSize: 16, // Réduit de 18 à 16
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6), // Réduit de 8 à 6
                  const Text(
                    'Vous pouvez créer jusqu\'à 2 cartes supplémentaires après avoir configuré le PIN de votre carte gratuite.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12, // Réduit de 14 à 12
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 12), // Réduit de 16 à 12
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const CreateCardScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Réduit
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Créer une carte'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Méthode pour formater le numéro de carte
  String _formatCardNumber(String number) {
    if (number.length < 16) return number;
    
    String formatted = '';
    for (int i = 0; i < number.length; i++) {
      if (i > 0 && i % 4 == 0) {
        formatted += ' ';
      }
      if (i < 4 || i >= number.length - 4) {
        formatted += number[i];
      } else {
        formatted += '•';
      }
    }
    return formatted;
  }

  /// Affiche les détails d'une carte
  void _showCardDetails(BuildContext context, Map<String, dynamic> cardData, String cardId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Détails de la carte'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Numéro: ${cardData['cardNumber']}'),
            Text('Date d\'expiration: ${cardData['expiryDate']}'),
            Text('CVV: ${cardData['cvv']}'),
            Text('Type: ${cardData['cardType']}'),
            Text('Statut: ${cardData['status']}'),
            if (cardData['isFreeCard'] == true) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'CARTE GRATUITE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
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

  // Méthode pour vérifier le code PIN avant de retourner la carte
  void _showPinVerificationDialog(BuildContext context, Map<String, dynamic> cardData, String cardId) {
    final TextEditingController pinController = TextEditingController();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Vérification du Code PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Veuillez entrer le code PIN de votre carte',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pinController,
                decoration: const InputDecoration(
                  labelText: 'Code PIN',
                  hintText: 'Entrez votre code PIN à 4 chiffres',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final enteredPin = pinController.text;
                if (enteredPin.length == 4) {
                  // Vérifier le code PIN
                  final cardService = Provider.of<CardService>(context, listen: false);
                  try {
                    final isValid = await cardService.verifyCardPin(cardId, enteredPin);
                    if (isValid) {
                      Navigator.of(context).pop();
                      // Afficher la carte retournée
                      _showFlippedCard(context, cardData, cardId);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Code PIN incorrect'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Erreur: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Le code PIN doit contenir 4 chiffres'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
              child: const Text('Vérifier'),
            ),
          ],
              );
            },
          );
        }

  // Méthode pour afficher la carte retournée
  void _showFlippedCard(BuildContext context, Map<String, dynamic> cardData, String cardId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: Container(
            height: 300,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  'Carte ${cardData['cardNumber'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: FlippableCardWidget(
                    cardNumber: cardData['cardNumber'] ?? '',
                    cardHolderName: cardData['cardHolderName'] ?? (_userProfile?['fullName'] ?? 'Titulaire'),
                    expiryDate: cardData['expiryDate'] ?? '',
                    cvv: cardData['cvv'] ?? '123',
                    balance: cardData['balance']?.toDouble() ?? 0.0,
                    currency: cardData['currency'] ?? 'EUR',
                    creationDate: cardData['createdAt']?.toDate(),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Fermer'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransactionsTab() {
    return const TransactionsTab();
  }

  Widget _buildSecurityTab() {
    // TODO: Implémenter l'onglet de sécurité
    return const Center(
      child: Text('Onglet de sécurité'),
    );
  }



  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(
                icon,
                size: 32,
                color: color,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
