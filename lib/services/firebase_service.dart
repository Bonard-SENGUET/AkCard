import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../firebase_options.dart';

class FirebaseService {
  static FirebaseFirestore? _firestore;
  static FirebaseStorage? _storage;

  // Getters pour accéder aux instances Firebase
  static FirebaseFirestore? get firestore {
    _ensureInitialized();
    return _firestore;
  }
  
  static FirebaseStorage? get storage {
    _ensureInitialized();
    return _storage;
  }
  
  // Getters avec vérification de null
  static FirebaseFirestore get firestoreRequired => _firestore ?? (throw Exception('Firestore non initialisé'));
  static FirebaseStorage get storageRequired => _storage ?? (throw Exception('Firebase Storage non initialisé'));

  /// Initialise Firebase pour l'application
  static Future<void> initialize() async {
    try {
      print('FirebaseService.initialize: Début de l\'initialisation...');
      
      // Vérifier que Firebase est bien initialisé
      if (Firebase.apps.isEmpty) {
        print('FirebaseService.initialize: Firebase n\'est pas initialisé, initialisation...');
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } else {
        print('FirebaseService.initialize: Firebase déjà initialisé');
      }
      
      // Récupérer les instances
      print('FirebaseService.initialize: Récupération des instances...');
      _firestore = FirebaseFirestore.instance;
      _storage = FirebaseStorage.instance;
      
      print('FirebaseService.initialize: Instances Firebase récupérées avec succès');
      print('FirebaseService.initialize: _firestore = ${_firestore != null ? "OK" : "NULL"}');
      print('FirebaseService.initialize: _storage = ${_storage != null ? "OK" : "NULL"}');
    } catch (e) {
      print('Erreur lors de l\'initialisation de FirebaseService: $e');
      print('Stack trace: ${StackTrace.current}');
      rethrow; // Faire rethrow pour voir l'erreur
    }
  }

  /// Vérifie et initialise Firebase si nécessaire
  static void _ensureInitialized() {
    if (_firestore == null || _storage == null) {
      print('FirebaseService: Initialisation automatique...');
      initialize().catchError((e) {
        print('Erreur lors de l\'initialisation automatique: $e');
      });
    }
  }

  /// Obtient une référence à une collection Firestore
  static CollectionReference<Map<String, dynamic>> getCollection(String path) {
    return _firestore!.collection(path);
  }

  /// Obtient une référence à un document Firestore
  static DocumentReference<Map<String, dynamic>> getDocument(String path) {
    return _firestore!.doc(path);
  }

  /// Obtient une référence au stockage Firebase
  static Reference getStorageRef(String path) {
    return _storage!.ref(path);
  }
}
