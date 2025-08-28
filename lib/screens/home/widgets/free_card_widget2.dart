import 'package:flutter/material.dart';
import '../../../services/card_service.dart';
import 'flippable_card_widget.dart';
import '../../cards/verify_card_pin_screen.dart' as verify_pin;

class FreeCardWidget2 extends StatefulWidget {
  final String cardId;
  final String cardNumber;
  final String expiryDate;
  final String cardHolderName;
  final bool hasPin;
  final VoidCallback onGeneratePin;
  final VoidCallback onViewDetails;
  final VoidCallback? onReturnToCards;

  const FreeCardWidget2({
    super.key,
    required this.cardId,
    required this.cardNumber,
    required this.expiryDate,
    required this.cardHolderName,
    required this.hasPin,
    required this.onGeneratePin,
    required this.onViewDetails,
    this.onReturnToCards,
  });

  @override
  State<FreeCardWidget2> createState() => _FreeCardWidget2State();
}

class _FreeCardWidget2State extends State<FreeCardWidget2> {
  bool _showBalance = false;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    try {
      // final balance = await _cardService.getCardBalance(widget.cardId); // supprimé
      // if (mounted) {
      //   setState(() {
      //     _balance = balance;
      //   });
      // }
    } catch (e) {
      print('Erreur lors du chargement du solde: $e');
    }
  }

  void _toggleBalanceVisibility() {
    setState(() {
      _showBalance = !_showBalance;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.of(context).size.height - 32, // pour forcer le contenu à prendre toute la hauteur
          ),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '💳 Mes Cartes',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Gérez vos cartes virtuelles et sécurisez-les avec un code PIN',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                          // Carte gratuite (le contenu interactif d'origine)
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF1E3A8A).withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Miniature carte façon Paysika
                                  Container(
                                    height: 54,
                                    margin: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF1E3A8A).withOpacity(0.18),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        const SizedBox(width: 18),
                                        const Icon(Icons.credit_card, color: Colors.white, size: 22),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _formatCardNumber(widget.cardNumber),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              letterSpacing: 2,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.18),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'GRATUIT',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 10,
                                              letterSpacing: 1,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 18),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: widget.onGeneratePin,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF10B981),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            elevation: 1,
                                          ),
                                          icon: const Icon(Icons.lock, size: 16),
                                          label: const Text('Générer PIN', style: TextStyle(fontSize: 13)),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: widget.hasPin
                                              ? () async {
                                                  bool pinOk = false;
                                                  String cardNumber = widget.cardNumber;
                                                  String cardHolderName = widget.cardHolderName;
                                                  String expiryDate = widget.expiryDate;
                                                  String cvv = '123';
                                                  double balance = 0.0;
                                                  String currency = 'EUR';
                                                  await showDialog<bool>(
                                                    context: context,
                                                    builder: (context) {
                                                      return Dialog(
                                                        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                                                        child: Padding(
                                                          padding: const EdgeInsets.all(24),
                                                          child: Column(
                                                            mainAxisSize: MainAxisSize.min,
                                                            mainAxisAlignment: MainAxisAlignment.center,
                                                            children: [
                                                              const Text('Carte VISA gratuite', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                                              const SizedBox(height: 24),
                                                              GestureDetector(
                                                                onTap: () async {
                                                                  final result = await Navigator.of(context).push<bool>(
                                                                    MaterialPageRoute(
                                                                      builder: (context) => verify_pin.VerifyCardPinScreen(
                                                                        cardId: widget.cardId,
                                                                        onSuccess: () {
                                                                          Navigator.of(context).pop(true);
                                                                        },
                                                                      ),
                                                                    ),
                                                                  );
                                                                  if (result == true && context.mounted) {
                                                                    pinOk = true;
                                                                    Navigator.of(context).pop();
                                                                  }
                                                                },
                                                                child: Center(
                                                                  child: Container(
                                                                    width: 340,
                                                                    height: 200,
                                                                    decoration: BoxDecoration(
                                                                      borderRadius: BorderRadius.circular(24),
                                                                      gradient: const LinearGradient(
                                                                        begin: Alignment.topLeft,
                                                                        end: Alignment.bottomRight,
                                                                        colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                                                                      ),
                                                                      boxShadow: [
                                                                        BoxShadow(
                                                                          color: const Color(0xFF1E3A8A).withOpacity(0.18),
                                                                          blurRadius: 16,
                                                                          offset: const Offset(0, 8),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                    child: Stack(
                                                                      children: [
                                                                        Positioned(
                                                                          top: 18,
                                                                          left: 18,
                                                                          child: Container(
                                                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                                            decoration: BoxDecoration(
                                                                              color: Colors.white.withOpacity(0.18),
                                                                              borderRadius: BorderRadius.circular(8),
                                                                            ),
                                                                            child: const Text('GRATUIT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                                                                          ),
                                                                        ),
                                                                        Positioned(
                                                                          top: 18,
                                                                          right: 18,
                                                                          child: Row(
                                                                            children: [
                                                                              const Text('VISA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20, letterSpacing: 2)),
                                                                              const SizedBox(width: 4),
                                                                              Icon(Icons.credit_card, color: Colors.white.withOpacity(0.7), size: 22),
                                                                            ],
                                                                          ),
                                                                        ),
                                                                        Center(
                                                                          child: Text(
                                                                            _formatCardNumber(widget.cardNumber),
                                                                            style: const TextStyle(
                                                                              color: Colors.white,
                                                                              fontWeight: FontWeight.bold,
                                                                              fontSize: 24,
                                                                              letterSpacing: 2,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(height: 24),
                                                              const Text('Touchez la carte pour visualiser le verso'),
                                                              const SizedBox(height: 10),
                                                              ElevatedButton(
                                                                onPressed: () => Navigator.of(context).pop(),
                                                                child: const Text('Fermer'),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  );
                                                  if (pinOk && mounted) {
                                                    Future.delayed(Duration.zero, () {
                                                      showDialog(
                                                        context: context,
                                                        builder: (context) {
                                                          return Dialog(
                                                            backgroundColor: Colors.white, // Fond blanc
                                                            insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                                                            child: Padding(
                                                              padding: const EdgeInsets.all(8),
                                                              child: FlippableCardWidget(
                                                                cardNumber: cardNumber,
                                                                cardHolderName: cardHolderName,
                                                                expiryDate: expiryDate,
                                                                cvv: cvv,
                                                                balance: balance,
                                                                currency: currency,
                                                                autoFlip: true,
                                                                lockOnBack: true, // Ajouté : la carte reste figée sur le verso
                                                                onBack: () {
                                                                  Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
                                                                  if (widget.onReturnToCards != null) {
                                                                    widget.onReturnToCards!();
                                                                  }
                                                                },
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    });
                                                  }
                                                }
                                              : null,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: widget.hasPin ? const Color(0xFF1E3A8A) : Colors.grey[400],
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            elevation: 1,
                                          ),
                                          icon: const Icon(Icons.visibility, size: 16),
                                          label: const Text('Visualiser', style: TextStyle(fontSize: 13)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (widget.hasPin)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10.0),
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton.icon(
                                          onPressed: () async {
                                            final confirm = await showDialog<bool>(
                                              context: context,
                                              builder: (context) => AlertDialog(
                                                title: const Text('Supprimer le code PIN'),
                                                content: const Text('Voulez-vous vraiment supprimer le code PIN de cette carte ?'),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.of(context).pop(false),
                                                    child: const Text('Annuler'),
                                                  ),
                                                  ElevatedButton(
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: Colors.red,
                                                      foregroundColor: Colors.white,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                    ),
                                                    onPressed: () => Navigator.of(context).pop(true),
                                                    child: const Text('Supprimer'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (confirm == true) {
                                              final cardService = CardService();
                                              await cardService.removePinForCard(widget.cardId);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Code PIN supprimé'),
                                                  backgroundColor: Colors.orange,
                                                ),
                                              );
                                              if (mounted) setState(() {});
                                            }
                                          },
                                          icon: const Icon(Icons.delete, color: Colors.white, size: 18),
                                          label: const Text('Supprimer le code PIN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                          style: TextButton.styleFrom(
                                            backgroundColor: Colors.red,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          // Infos titulaire/expire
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
                                      widget.cardHolderName,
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
                                    Text(
                                      widget.expiryDate,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                // Message informatif pour les nouvelles cartes tout en bas
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Icon(
                            Icons.add_circle_outline,
                            size: 32,
                            color: Colors.blue[400],
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Créer une nouvelle carte',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Vous pouvez créer jusqu\'à 2 cartes supplémentaires après avoir configuré le PIN de votre carte gratuite.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 0),
                          ElevatedButton(
                            onPressed: widget.onGeneratePin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E3A8A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
                ),
                
                const SizedBox(height: 0.001),
                 
              ],
            ),
          ),
        ),
      ),
    );
  }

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
        formatted += '*';
      }
    }
    return formatted;
  }
}
