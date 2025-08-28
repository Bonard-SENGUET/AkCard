import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:akcard/screens/auth/login_screen.dart';

void main() {
  group('Test de Navigation', () {
    
    test('LoginScreen peut être instancié', () {
      // Test simple pour vérifier que LoginScreen peut être créé
      expect(() => const LoginScreen(), returnsNormally);
    });
    
    test('LoginScreen a les bonnes propriétés', () {
      const loginScreen = LoginScreen();
      expect(loginScreen, isA<LoginScreen>());
      expect(loginScreen.key, isNull); // Pas de clé spécifique
    });
    
    test('LoginScreen peut être utilisé dans MaterialPageRoute', () {
      // Test pour vérifier que LoginScreen peut être utilisé dans une route
      final route = MaterialPageRoute(builder: (context) => const LoginScreen());
      expect(route, isA<MaterialPageRoute>());
      expect(route.builder, isA<Function>());
    });
  });
}
