import 'package:flutter/material.dart';
import '../../services/card_service.dart';

class VerifyCardPinScreen extends StatefulWidget {
  final String cardId;
  final VoidCallback onSuccess;
  const VerifyCardPinScreen({super.key, required this.cardId, required this.onSuccess});

  @override
  State<VerifyCardPinScreen> createState() => _VerifyCardPinScreenState();
}

class _VerifyCardPinScreenState extends State<VerifyCardPinScreen> {
  final _pinController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _verifyPin() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final pin = _pinController.text;
    if (pin.length != 4) {
      setState(() {
        _isLoading = false;
        _error = 'Le code PIN doit contenir 4 chiffres';
      });
      return;
    }
    try {
      final cardService = CardService();
      final isValid = await cardService.verifyCardPin(widget.cardId, pin);
      if (isValid) {
        widget.onSuccess();
        if (mounted) Navigator.of(context).pop();
      } else {
        setState(() {
          _error = 'Code PIN incorrect';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Erreur: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vérification du Code PIN'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock, size: 48, color: Color(0xFF1E3A8A)),
              const SizedBox(height: 24),
              const Text(
                'Entrez le code PIN de votre carte',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Code PIN',
                  border: OutlineInputBorder(),
                  errorText: _error,
                  counterText: '',
                ),
                onSubmitted: (_) => _verifyPin(),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _verifyPin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Vérifier', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
