import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import '../../services/auth_service.dart';
import '../../services/gemini_service.dart';
import '../home/home_screen.dart';
import 'login_screen.dart'; // Ajout de l'import pour LoginScreen

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  
  File? _identityDocumentFront;
  File? _identityDocumentBack;
  File? _selfiePhoto;
  bool _isLoading = false;
  bool _isCameraInitialized = false;
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0; // 0 = caméra arrière, 1 = caméra frontale
  bool _isIdentityVerified = false; // Nouveau: statut de vérification IA
  bool _isVerifyingIdentity = false; // Nouveau: en cours de vérification
  Map<String, dynamic>? _extractedIdentityData; // Nouveau: stocker les données extraites

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      print('🔧 Début de l\'initialisation de la caméra');
      
      // Attendre un peu pour s'assurer que l'appareil est prêt
      await Future.delayed(const Duration(milliseconds: 500));
      
      _cameras = await availableCameras();
      print('📱 Caméras disponibles: ${_cameras.length}');
      
      if (_cameras.isNotEmpty) {
        // Par défaut, utiliser la caméra arrière (index 0)
        _selectedCameraIndex = 0;
        
        // Si il y a une caméra frontale, l'utiliser pour les selfies
        for (int i = 0; i < _cameras.length; i++) {
          if (_cameras[i].lensDirection == CameraLensDirection.front) {
            _selectedCameraIndex = i;
            print('📱 Caméra frontale trouvée à l\'index $i');
            break;
          }
        }
        
        print('📱 Utilisation de la caméra: ${_cameras[_selectedCameraIndex].name}');
        print('📱 Direction: ${_cameras[_selectedCameraIndex].lensDirection}');
        
        // Libérer l'ancien contrôleur s'il existe
        if (_cameraController != null) {
          await _cameraController!.dispose();
          _cameraController = null;
        }
        
        _cameraController = CameraController(
          _cameras[_selectedCameraIndex], 
          ResolutionPreset.medium,
          enableAudio: false, // Désactiver l'audio pour éviter les conflits
        );
        
        print('🔧 Initialisation du contrôleur de caméra...');
        await _cameraController!.initialize();
        
        // Vérifier que la caméra est vraiment initialisée
        if (!_cameraController!.value.isInitialized) {
          throw Exception('La caméra n\'a pas pu être initialisée correctement');
        }
        
        print('✅ Caméra initialisée avec succès');
        print('📱 Initialisée: ${_cameraController!.value.isInitialized}');
        
        setState(() {
          _isCameraInitialized = true;
        });
      } else {
        print('❌ Aucune caméra disponible');
        throw Exception('Aucune caméra disponible sur cet appareil');
      }
    } catch (e) {
      print('❌ Erreur lors de l\'initialisation de la caméra: $e');
      print('❌ Type d\'erreur: ${e.runtimeType}');
      print('❌ Stack trace: ${StackTrace.current}');
      
      // Réinitialiser l'état
      _isCameraInitialized = false;
      if (_cameraController != null) {
        await _cameraController!.dispose();
        _cameraController = null;
      }
      
      // Afficher un message d'erreur plus détaillé
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Erreur caméra: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  /// Change de caméra (frontale/arrière)
  Future<void> _switchCamera() async {
    if (_cameras.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Une seule caméra disponible sur cet appareil'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Demander confirmation si une photo existe déjà
    if (_selfiePhoto != null) {
      final bool? shouldTakeNewPhoto = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Changer de caméra'),
            content: const Text(
              'Voulez-vous prendre une nouvelle photo avec la caméra sélectionnée ?\n\n'
              'La photo précédente sera supprimée.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Non'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Oui'),
              ),
            ],
          );
        },
      );

      if (shouldTakeNewPhoto != true) {
        return; // L'utilisateur a annulé
      }

      // Supprimer la photo précédente et réinitialiser le statut
      setState(() {
        _selfiePhoto = null;
        _isIdentityVerified = false;
      });
    }

    try {
      setState(() {
        _isCameraInitialized = false;
        // Réinitialiser le statut de vérification lors du changement de caméra
        _isIdentityVerified = false;
      });

      // Libérer l'ancien contrôleur
      if (_cameraController != null) {
        await _cameraController!.dispose();
        _cameraController = null;
      }

      // Changer de caméra
      _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
      print('📱 Changement vers la caméra: ${_cameras[_selectedCameraIndex].name}');
      print('📱 Direction: ${_cameras[_selectedCameraIndex].lensDirection}');

      // Initialiser la nouvelle caméra
      _cameraController = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      
      setState(() {
        _isCameraInitialized = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('📱 Caméra changée: ${_cameras[_selectedCameraIndex].lensDirection == CameraLensDirection.front ? "Frontale" : "Arrière"}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('❌ Erreur lors du changement de caméra: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Erreur lors du changement de caméra: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _pickIdentityDocument(bool isFront) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.camera);
      
      if (image != null) {
        setState(() {
          if (isFront) {
            _identityDocumentFront = File(image.path);
          } else {
            _identityDocumentBack = File(image.path);
          }
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${isFront ? "Recto" : "Verso"} capturé !'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Erreur: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _takeSelfiePhoto() async {
    print('📸 Début de la prise de photo');
    
    if (!_isCameraInitialized) {
      print('❌ Caméra non initialisée');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Caméra non initialisée. Veuillez redémarrer l\'application.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      print('📸 Vérification de l\'état de la caméra...');
      print('📸 Caméra initialisée: ${_cameraController?.value.isInitialized}');
      print('📸 Caméra en cours d\'enregistrement: ${_cameraController?.value.isRecordingVideo}');
      print('📸 Caméra en cours de prise de photo: ${_cameraController?.value.isTakingPicture}');
      
      setState(() {
        _isLoading = true;
        // Réinitialiser le statut de vérification pour la nouvelle photo
        _isIdentityVerified = false;
      });

      // Vérifier que la caméra est bien initialisée
      if (_cameraController == null || !_cameraController!.value.isInitialized) {
        throw Exception('Caméra non initialisée ou non disponible');
      }

      // Attendre un peu avant de prendre la photo pour s'assurer que la caméra est stable
      await Future.delayed(const Duration(milliseconds: 300));

      print('📸 Prise de la photo...');
      final XFile photo = await _cameraController!.takePicture();
      print('✅ Photo prise avec succès: ${photo.path}');
      
      setState(() {
        _selfiePhoto = File(photo.path);
        _isLoading = false;
      });
      
      // Vérifier l'identité avec l'IA si on a le recto et la selfie
      if (_identityDocumentFront != null && _selfiePhoto != null) {
        await _verifyIdentityWithAI();
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Photo prise avec succès !'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('❌ Erreur lors de la prise de photo: $e');
      print('❌ Type d\'erreur: ${e.runtimeType}');
      print('❌ Stack trace: ${StackTrace.current}');
      
      setState(() {
        _isLoading = false;
      });
      
      // Afficher un message d'erreur détaillé
      String errorMessage = 'Erreur lors de la prise de photo';
      if (e.toString().contains('CameraException')) {
        if (e.toString().contains('ImageReader')) {
          errorMessage = 'Erreur de la caméra Android. Essayez de redémarrer l\'application.';
        } else if (e.toString().contains('permission')) {
          errorMessage = 'Permission caméra refusée. Veuillez autoriser l\'accès à la caméra.';
        } else if (e.toString().contains('not initialized')) {
          errorMessage = 'Caméra non initialisée. Veuillez redémarrer l\'application.';
        } else {
          errorMessage = 'Erreur de la caméra: ${e.toString()}';
        }
      } else {
        errorMessage = 'Erreur: ${e.toString()}';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
      
      // En cas d'erreur critique, réinitialiser la caméra
      if (e.toString().contains('ImageReader') || e.toString().contains('null object reference')) {
        print('🔄 Réinitialisation de la caméra suite à une erreur critique...');
        _isCameraInitialized = false;
        if (_cameraController != null) {
          await _cameraController!.dispose();
          _cameraController = null;
        }
        // Réessayer d'initialiser la caméra
        await Future.delayed(const Duration(seconds: 1));
        _initializeCamera();
      }
    }
  }

  /// Vérifie l'identité avec l'IA Gemini
  Future<void> _verifyIdentityWithAI() async {
    if (_identityDocumentFront == null || _selfiePhoto == null) {
      print('❌ Impossible de vérifier l\'identité: documents manquants');
      return;
    }

    setState(() {
      _isVerifyingIdentity = true;
    });

    // Afficher l'alerte de traitement en cours
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return WillPopScope(
            onWillPop: () async => false, // Empêcher la fermeture
            child: AlertDialog(
              backgroundColor: Colors.white,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 20),
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E3A8A)),
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    GeminiService.getProcessingMessage(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E3A8A),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Vérification de votre identité en cours...',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    try {
      print('🔍 Début de la vérification d\'identité avec Gemini');
      
      final verificationResult = await GeminiService.compareFaces(
        identityDocumentFront: _identityDocumentFront!,
        selfiePhoto: _selfiePhoto!,
      );
      
      print('✅ Vérification Gemini terminée: $verificationResult');
      
      // Fermer l'alerte de traitement
      if (mounted) {
        Navigator.of(context).pop();
      }
      
      if (verificationResult['success']) {
        final bool isValid = GeminiService.isIdentityValid(verificationResult);
        final String userMessage = GeminiService.getUserMessage(verificationResult);
        
        setState(() {
          _isIdentityVerified = isValid;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(userMessage),
              backgroundColor: isValid ? Colors.green : Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
        
        print('🔍 Résultat de la vérification: ${isValid ? "SUCCÈS" : "ÉCHEC"}');
        print('🔍 Score de ressemblance: ${verificationResult['similarity_score']}%');
        print('🔍 Même personne: ${verificationResult['is_same_person']}');
        print('🔍 Confiance: ${verificationResult['confidence']}');
        
      } else {
        print('❌ Échec de la vérification Gemini: ${verificationResult['error']}');
        setState(() {
          _isIdentityVerified = false;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Erreur lors de la vérification: ${verificationResult['error']}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Erreur lors de la vérification IA: $e');
      
      // Fermer l'alerte de traitement en cas d'erreur
      if (mounted) {
        Navigator.of(context).pop();
      }
      
      setState(() {
        _isIdentityVerified = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Erreur lors de la vérification IA: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      setState(() {
        _isVerifyingIdentity = false;
      });
    }
  }

  /// Analyse le document d'identité avec Gemini
  Future<void> _analyzeIdentityDocument() async {
    if (_identityDocumentFront == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Veuillez d\'abord capturer le recto de votre pièce d\'identité'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print('🔍 Début de l\'analyse du document d\'identité...');
      
      // Afficher l'alerte de traitement en cours
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return WillPopScope(
              onWillPop: () async => false,
              child: AlertDialog(
                backgroundColor: Colors.white,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 20),
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E3A8A)),
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      '🔍 Analyse du document d\'identité...',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E3A8A),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Extraction des informations en cours...',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }

      // Analyser le document avec Gemini
      final analysisResult = await GeminiService.analyzeIdentityDocument(_identityDocumentFront!);
      
      // Fermer l'alerte de traitement
      if (mounted) {
        Navigator.of(context).pop();
      }

      print('✅ Analyse du document terminée: $analysisResult');

      if (mounted) {
        // Afficher le résultat de l'analyse
        final message = GeminiService.getDocumentAnalysisMessage(analysisResult);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: analysisResult['success'] ? Colors.green : Colors.orange,
            duration: Duration(seconds: analysisResult['success'] ? 8 : 5),
          ),
        );

        // Si l'analyse est réussie, pré-remplir les champs avec les informations extraites
        if (analysisResult['success'] && analysisResult['extractedData'] != null) {
          final extractedData = analysisResult['extractedData'];
          
          setState(() {
            if (extractedData['surname'] != null) {
              // Extraire le nom de famille et le mettre dans le champ nom complet
              final surname = extractedData['surname'].toString();
              final givenNames = extractedData['givenNames']?.toString() ?? '';
              _fullNameController.text = '$surname $givenNames'.trim();
            }
            
            // Stocker les informations extraites pour utilisation ultérieure
            _extractedIdentityData = {
              'surname': extractedData['surname'],
              'givenNames': extractedData['givenNames'],
              'dateOfBirth': extractedData['dateOfBirth'],
              'analysisResult': analysisResult,
            };
          });

          print('✅ Champs pré-remplis avec les informations extraites');
        }
      }
      
    } catch (e) {
      print('❌ Erreur lors de l\'analyse du document: $e');
      
      // Fermer l'alerte de traitement en cas d'erreur
      if (mounted) {
        Navigator.of(context).pop();
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Erreur lors de l\'analyse du document: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _nextStep() {
    if (_currentStep == 0) {
      // Valider la première étape
      if (_formKey.currentState!.validate()) {
        setState(() {
          _currentStep = 1;
        });
      }
    } else if (_currentStep == 1) {
      // Valider la deuxième étape - Vérifier que l'analyse a été effectuée
      if (_identityDocumentFront != null && _identityDocumentBack != null) {
        // Vérifier que l'analyse du document d'identité a été effectuée
        if (_extractedIdentityData == null || !GeminiService.isDocumentAnalyzed(_extractedIdentityData!['analysisResult'])) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⚠️ Veuillez analyser votre document d\'identité avant de continuer'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
          return;
        }
        
        setState(() {
          _currentStep = 2;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Veuillez capturer le recto et le verso de votre pièce d\'identité'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  Future<void> _createAccount() async {
    if (_selfiePhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Veuillez prendre votre photo de vérification'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Vérifier que l'identité a été validée par l'IA
    if (!_isIdentityVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Votre identité n\'a pas été vérifiée. Veuillez prendre une photo plus claire ou réessayer.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⏳ Création de votre compte en cours...'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 3),
        ),
      );
      
      print('🚀 Début de la création du compte...');
      
      // Créer le compte avec toutes les informations
      final userData = await authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _fullNameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        identityDocumentFront: _identityDocumentFront!,
        identityDocumentBack: _identityDocumentBack!,
        selfieVideo: _selfiePhoto!,
      );

      print('✅ Compte créé avec succès: ${userData['uid']}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Compte créé avec succès ! Redirection vers la connexion...'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        
        // Attendre un peu avant la redirection
        await Future.delayed(const Duration(seconds: 3));
        
        print('🔄 Tentative de redirection vers LoginScreen...');
        print('🔄 Context mounted: $mounted');
        print('🔄 Navigator disponible: ${Navigator.of(context)}');
        
        try {
          // Rediriger vers la page de login pour s'authentifier
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
          );
          print('✅ Redirection vers LoginScreen réussie !');
        } catch (navigationError) {
          print('❌ Erreur lors de la redirection: $navigationError');
          print('❌ Type d\'erreur de navigation: ${navigationError.runtimeType}');
          
          // En cas d'erreur de navigation, essayer une approche alternative
          try {
            print('🔄 Tentative de redirection alternative...');
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
            print('✅ Redirection alternative réussie !');
          } catch (alternativeError) {
            print('❌ Échec de la redirection alternative: $alternativeError');
            
            // Dernière tentative avec une navigation simple
            try {
              print('🔄 Dernière tentative avec push simple...');
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
              print('✅ Navigation simple réussie !');
            } catch (finalError) {
              print('❌ Toutes les tentatives de navigation ont échoué: $finalError');
              
              // Afficher un message d'erreur à l'utilisateur
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('⚠️ Compte créé mais erreur de redirection. Veuillez retourner manuellement à la page de connexion.'),
                    backgroundColor: Colors.orange,
                    duration: Duration(seconds: 10),
                  ),
                );
              }
            }
          }
        }
      }
    } catch (e) {
      print('❌ Erreur lors de l\'inscription: $e');
      print('❌ Type d\'erreur: ${e.runtimeType}');
      
      if (mounted) {
        String errorMessage = 'Erreur lors de l\'inscription';
        
        // Gérer les erreurs spécifiques
        if (e.toString().contains('Un compte avec cet email existe déjà')) {
          errorMessage = '❌ Un compte avec cet email existe déjà. Veuillez utiliser un autre email ou vous connecter.';
        } else if (e.toString().contains('Un compte avec ce numéro de téléphone existe déjà')) {
          errorMessage = '❌ Un compte avec ce numéro de téléphone existe déjà. Veuillez utiliser un autre numéro ou vous connecter.';
        } else if (e.toString().contains('Erreur de connexion réseau')) {
          errorMessage = '🌐 Erreur de connexion réseau. Vérifiez votre connexion Internet et réessayez.';
        } else if (e.toString().contains('Firebase n\'est pas initialisé')) {
          errorMessage = '🔥 Erreur Firebase. Veuillez redémarrer l\'application.';
        } else {
          errorMessage = '❌ Erreur lors de l\'inscription: ${e.toString()}';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 8),
          ),
        );
      }
    } finally {
      // Toujours remettre _isLoading à false, même en cas d'erreur
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        print('🔄 État de chargement remis à false');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Inscription'),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Indicateur de progression
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStepIndicator(0, 'Informations', Icons.person),
                    _buildStepIndicator(1, 'Pièce d\'identité', Icons.badge),
                    _buildStepIndicator(2, 'Photo', Icons.camera_alt),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  _getStepTitle(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _getStepDescription(),
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          
          // Contenu de l'étape
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _buildStepContent(),
            ),
          ),
          
          // Boutons de navigation
          Container(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _previousStep,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E3A8A),
                        side: const BorderSide(color: Color(0xFF1E3A8A)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Précédent',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _getNextButtonEnabled() ? (_currentStep < 2 ? _nextStep : _createAccount) : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _getNextButtonColor(),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            _getNextButtonText(),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

  Widget _buildStepIndicator(int step, String title, IconData icon) {
    final isActive = _currentStep == step;
    final isCompleted = _currentStep > step;
    
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isCompleted ? Colors.green : isActive ? Colors.white : Colors.white.withOpacity(0.3),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Icon(
            icon,
            color: isCompleted ? Colors.white : isActive ? const Color(0xFF1E3A8A) : Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white70,
            fontSize: 12,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case 0:
        return 'Informations Personnelles';
      case 1:
        return 'Pièce d\'Identité';
      case 2:
        return 'Photo de Vérification';
      default:
        return '';
    }
  }

  String _getStepDescription() {
    switch (_currentStep) {
      case 0:
        return 'Remplissez vos informations de base';
      case 1:
        return 'Capturez votre pièce d\'identité';
      case 2:
        return 'Prenez votre photo de vérification';
      default:
        return '';
    }
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildPersonalInfoStep();
      case 1:
        return _buildIdentityDocumentStep();
      case 2:
        return _buildFaceVerificationStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPersonalInfoStep() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.person_add,
                  size: 48,
                  color: Colors.blue[700],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Informations de base',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Remplissez vos informations personnelles pour créer votre compte',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Nom complet
          TextFormField(
            controller: _fullNameController,
            decoration: const InputDecoration(
              labelText: 'Nom complet',
              hintText: 'Votre nom et prénom',
              prefixIcon: Icon(Icons.person),
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Veuillez entrer votre nom complet';
              }
              return null;
            },
          ),
          
          const SizedBox(height: 16),
          
          // Email
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'votre.email@exemple.com',
              prefixIcon: Icon(Icons.email),
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Veuillez entrer votre email';
              }
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                return 'Veuillez entrer un email valide';
              }
              return null;
            },
          ),
          
          const SizedBox(height: 16),
          
          // Numéro de téléphone
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Numéro de téléphone',
              hintText: '6XXXXXXXX',
              prefixIcon: Icon(Icons.phone),
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Veuillez entrer votre numéro de téléphone';
              }
              return null;
            },
          ),
          
          const SizedBox(height: 16),
          
          // Mot de passe
          TextFormField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mot de passe',
              hintText: 'Votre mot de passe',
              prefixIcon: Icon(Icons.lock),
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Veuillez entrer un mot de passe';
              }
              if (value.length < 6) {
                return 'Le mot de passe doit contenir au moins 6 caractères';
              }
              return null;
            },
          ),
          
          const SizedBox(height: 16),
          
          // Confirmation du mot de passe
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Confirmer le mot de passe',
              hintText: 'Confirmez votre mot de passe',
              prefixIcon: Icon(Icons.lock),
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Veuillez confirmer votre mot de passe';
              }
              if (value != _passwordController.text) {
                return 'Les mots de passe ne correspondent pas';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityDocumentStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange[200]!),
          ),
          child: Column(
            children: [
              Icon(
                Icons.badge,
                size: 48,
                color: Colors.orange[700],
              ),
              const SizedBox(height: 16),
              const Text(
                'Pièce d\'identité',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Capturez le recto et le verso de votre pièce d\'identité',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 24),
        
        // Recto de la pièce d'identité
        const Text(
          'Recto de la Pièce d\'Identité',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E3A8A),
          ),
        ),
        const SizedBox(height: 16),
        
        Center(
          child: Container(
            width: 200, // Largeur augmentée pour correspondre aux cartes d'identité
            height: 300, // Hauteur augmentée pour correspondre aux cartes d'identité
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!, width: 2),
            ),
            child: _identityDocumentFront != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _identityDocumentFront!,
                      fit: BoxFit.cover,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo,
                        size: 32,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Aucune photo du recto',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Boutons pour le recto
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _pickIdentityDocument(true),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capturer le Recto'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _identityDocumentFront != null ? _analyzeIdentityDocument : null,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Analyser'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _identityDocumentFront != null ? const Color(0xFF10B981) : Colors.grey,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        
        // Affichage des informations extraites
        if (_extractedIdentityData != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green[700],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Informations extraites du document',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Nom : ${_extractedIdentityData!['surname']}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green[700],
                  ),
                ),
                Text(
                  'Prénoms : ${_extractedIdentityData!['givenNames']}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green[700],
                  ),
                ),
                Text(
                  'Date de naissance : ${_extractedIdentityData!['dateOfBirth']}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green[700],
                  ),
                ),
              ],
            ),
          ),
        ],
        
        const SizedBox(height: 24),
        
        // Verso de la pièce d'identité
        const Text(
          'Verso de la Pièce d\'Identité',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E3A8A),
          ),
        ),
        const SizedBox(height: 16),
        
        Center(
          child: Container(
            width: 200, // Largeur augmentée pour correspondre aux cartes d'identité
            height: 300, // Hauteur augmentée pour correspondre aux cartes d'identité
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!, width: 2),
            ),
            child: _identityDocumentBack != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      _identityDocumentBack!,
                      fit: BoxFit.cover,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo,
                        size: 32,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Aucune photo du verso',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
          ),
        ),
        
        const SizedBox(height: 16),
        
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _pickIdentityDocument(false),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Capturer le Verso'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFaceVerificationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Instructions
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Column(
            children: [
              Icon(
                Icons.verified_user,
                size: 48,
                color: Colors.green[700],
              ),
              const SizedBox(height: 16),
              const Text(
                'Vérification du Visage',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Assurez-vous d\'être dans un endroit bien éclairé et regardez directement la caméra. Votre visage doit être clairement visible sur la photo.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 24),
        
        // Prévisualisation de la caméra
        const Text(
          'Photo de Vérification',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E3A8A),
          ),
        ),
        const SizedBox(height: 16),
        
        // Sélecteur de caméra avec meilleure visibilité
        if (_cameras.length > 1)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.switch_camera,
                  color: Colors.blue[700],
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Caméra: ${_cameras.isNotEmpty ? (_cameras[_selectedCameraIndex].lensDirection == CameraLensDirection.front ? "Frontale" : "Arrière") : "Non disponible"}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.blue[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _switchCamera,
                  icon: const Icon(Icons.switch_camera, size: 16),
                  label: const Text('Changer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[600],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        
        if (_cameras.length > 1) const SizedBox(height: 16),
        
        // Indicateur de statut de vérification en haut
        if (_selfiePhoto != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _isIdentityVerified ? Colors.green[50] : Colors.red[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isIdentityVerified ? Colors.green[200]! : Colors.red[200]!,
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _isIdentityVerified ? Icons.verified : Icons.error_outline,
                  color: _isIdentityVerified ? Colors.green[700] : Colors.red[700],
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isIdentityVerified ? 'Identité Vérifiée' : 'Identité Non Vérifiée',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _isIdentityVerified ? Colors.green[700] : Colors.red[700],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isIdentityVerified 
                          ? 'Vous pouvez maintenant créer votre compte'
                          : 'Veuillez prendre une photo plus claire ou réessayer',
                        style: TextStyle(
                          fontSize: 14,
                          color: _isIdentityVerified ? Colors.green[600] : Colors.red[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        
        if (_selfiePhoto != null) const SizedBox(height: 16),
        
        Center(
          child: Container(
            width: 200, // Largeur augmentée pour correspondre aux cartes d'identité
            height: 300, // Hauteur augmentée pour correspondre aux cartes d'identité
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: _selfiePhoto != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        Image.file(
                          _selfiePhoto!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                        ),
                        // Indicateur de statut de vérification
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isIdentityVerified ? Colors.green : Colors.red,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _isIdentityVerified ? '✅ Vérifié' : '❌ Non vérifié',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : _isCameraInitialized
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CameraPreview(_cameraController!),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt,
                            size: 48,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Caméra en cours d\'initialisation...',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Bouton de prise de photo avec meilleure gestion des états
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isCameraInitialized ? _takeSelfiePhoto : null,
            icon: Icon(_isLoading ? Icons.hourglass_empty : Icons.camera_alt),
            label: Text(_isLoading ? 'Prise en cours...' : 'Prendre ma Photo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _isCameraInitialized ? Colors.green : Colors.grey,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        
        const SizedBox(height: 24),
        
        // Informations de sécurité
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.security,
                    color: Colors.blue[700],
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Sécurité et Confidentialité',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[700],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '• Vos informations sont chiffrées et sécurisées\n'
                '• Nous ne partageons jamais vos données\n'
                '• La vérification d\'identité est obligatoire pour la sécurité',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.blue[700],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _getNextButtonEnabled() {
    if (_currentStep == 0) {
      return true; // Toujours activé pour la première étape
    } else if (_currentStep == 1) {
      // Vérifier que les documents sont capturés ET analysés
      return _identityDocumentFront != null && 
             _identityDocumentBack != null && 
             _extractedIdentityData != null &&
             GeminiService.isDocumentAnalyzed(_extractedIdentityData!['analysisResult']);
    } else if (_currentStep == 2) {
      // Pour l'étape 2, vérifier que l'identité est vérifiée
      return _isIdentityVerified;
    }
    return true;
  }

  Color _getNextButtonColor() {
    if (_currentStep == 0) {
      return const Color(0xFF1E3A8A);
    } else if (_currentStep == 1) {
      // Grisé si l'analyse n'a pas été effectuée
      return _identityDocumentFront != null && 
             _identityDocumentBack != null && 
             _extractedIdentityData != null &&
             GeminiService.isDocumentAnalyzed(_extractedIdentityData!['analysisResult'])
             ? const Color(0xFF1E3A8A) 
             : Colors.grey;
    } else if (_currentStep == 2) {
      // Grisé si l'identité n'est pas vérifiée
      return _isIdentityVerified ? const Color(0xFF1E3A8A) : Colors.grey;
    }
    return const Color(0xFF1E3A8A);
  }

  String _getNextButtonText() {
    if (_currentStep == 0) {
      return 'Suivant';
    } else if (_currentStep == 1) {
      if (_identityDocumentFront == null || _identityDocumentBack == null) {
        return 'Capturer les documents';
      } else if (_extractedIdentityData == null || !GeminiService.isDocumentAnalyzed(_extractedIdentityData!['analysisResult'])) {
        return 'Analyser le document';
      } else {
        return 'Suivant';
      }
    } else if (_currentStep == 2) {
      return _isIdentityVerified ? 'Créer mon compte' : 'Identité non vérifiée';
    }
    return 'Suivant';
  }
}
