import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BiometricAuthService {
  static final BiometricAuthService _instance =
      BiometricAuthService._internal();
  factory BiometricAuthService() => _instance;
  BiometricAuthService._internal();

  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// Vérifie si l'authentification biométrique est disponible sur l'appareil
  Future<bool> isBiometricAvailable() async {
    try {
      final bool isAvailable = await _localAuth.canCheckBiometrics;
      final bool isDeviceSupported = await _localAuth.isDeviceSupported();

      return isAvailable && isDeviceSupported;
    } catch (e) {
      print(
          'Erreur lors de la vérification de la disponibilité biométrique: $e');
      return false;
    }
  }

  /// Récupère la liste des biométries disponibles
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      final List<BiometricType> availableBiometrics =
          await _localAuth.getAvailableBiometrics();
      return availableBiometrics;
    } catch (e) {
      print('Erreur lors de la récupération des biométries disponibles: $e');
      return [];
    }
  }

  /// Authentifie l'utilisateur avec la biométrie
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = false,
    bool stickyAuth = false,
    bool sensitiveTransaction = true,
  }) async {
    try {
      // Vérifier d'abord si la biométrie est disponible
      final bool isAvailable = await isBiometricAvailable();
      if (!isAvailable) {
        throw Exception(
            'L\'authentification biométrique n\'est pas disponible');
      }

      // Effectuer l'authentification
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          stickyAuth: stickyAuth,
          sensitiveTransaction: sensitiveTransaction,
        ),
      );

      return didAuthenticate;
    } on PlatformException catch (e) {
      print(
          'Erreur plateforme lors de l\'authentification biométrique: ${e.message}');

      switch (e.code) {
        case 'NotAvailable':
          throw Exception(
              'L\'authentification biométrique n\'est pas disponible');
        case 'NotEnrolled':
          throw Exception(
              'Aucune biométrie n\'est configurée sur cet appareil');
        case 'PasscodeNotSet':
          throw Exception(
              'Aucun code d\'accès n\'est configuré sur cet appareil');
        case 'BiometricOnlyNotSupported':
          throw Exception(
              'L\'authentification biométrique uniquement n\'est pas supportée');
        case 'UserCancel':
          return false; // L'utilisateur a annulé
        case 'UserFallback':
          return false; // L'utilisateur a choisi d'utiliser le code d'accès
        case 'SystemCancel':
          throw Exception('L\'authentification a été annulée par le système');
        case 'InvalidContext':
          throw Exception('Contexte d\'authentification invalide');
        case 'NotRecognized':
          throw Exception('Biométrie non reconnue');
        case 'LockedOut':
          throw Exception(
              'Trop de tentatives échouées, veuillez réessayer plus tard');
        case 'PermanentlyLockedOut':
          throw Exception(
              'Authentification biométrique définitivement bloquée');
        default:
          throw Exception(
              'Erreur d\'authentification biométrique: ${e.message}');
      }
    } catch (e) {
      print('Erreur générale lors de l\'authentification biométrique: $e');
      throw Exception(
          'Erreur inattendue lors de l\'authentification biométrique');
    }
  }

  /// Active l'authentification biométrique pour un utilisateur
  Future<bool> enableBiometricAuth(String userContact) async {
    try {
      // Vérifier si la biométrie est disponible
      final bool isAvailable = await isBiometricAvailable();
      if (!isAvailable) {
        throw Exception(
            'L\'authentification biométrique n\'est pas disponible');
      }

      // Demander à l'utilisateur de s'authentifier pour confirmer
      final bool isAuthenticated = await authenticate(
        localizedReason:
            'Authentifiez-vous pour activer la connexion biométrique',
        biometricOnly: true,
      );

      if (isAuthenticated) {
        // Sauvegarder les informations pour la connexion biométrique
        await _storage.write(key: 'biometricEnabled', value: 'true');
        await _storage.write(key: 'biometric_contact', value: userContact);

        return true;
      }

      return false;
    } catch (e) {
      print(
          'Erreur lors de l\'activation de l\'authentification biométrique: $e');
      return false;
    }
  }

  /// Désactive l'authentification biométrique
  Future<void> disableBiometricAuth() async {
    try {
      await _storage.delete(key: 'biometricEnabled');
      await _storage.delete(key: 'biometric_contact');
    } catch (e) {
      print(
          'Erreur lors de la désactivation de l\'authentification biométrique: $e');
    }
  }

  /// Vérifie si l'authentification biométrique est activée
  Future<bool> isBiometricEnabled() async {
    try {
      final String? isEnabled = await _storage.read(key: 'biometricEnabled');
      return isEnabled == 'true';
    } catch (e) {
      print('Erreur lors de la vérification de l\'état biométrique: $e');
      return false;
    }
  }

  /// Récupère le contact sauvegardé pour la biométrie
  Future<String?> getBiometricContact() async {
    try {
      return await _storage.read(key: 'biometric_contact');
    } catch (e) {
      print('Erreur lors de la récupération du contact biométrique: $e');
      return null;
    }
  }

  /// Méthode utilitaire pour obtenir le type de biométrie principal
  Future<String> getPrimaryBiometricType() async {
    try {
      final List<BiometricType> availableBiometrics =
          await getAvailableBiometrics();

      if (availableBiometrics.contains(BiometricType.face)) {
        return 'Face ID';
      } else if (availableBiometrics.contains(BiometricType.fingerprint)) {
        return 'Touch ID';
      } else if (availableBiometrics.contains(BiometricType.iris)) {
        return 'Iris';
      } else if (availableBiometrics.contains(BiometricType.strong)) {
        return 'Biométrie forte';
      } else if (availableBiometrics.contains(BiometricType.weak)) {
        return 'Biométrie faible';
      } else {
        return 'Biométrie';
      }
    } catch (e) {
      return 'Biométrie';
    }
  }

  /// Authentification avec gestion des erreurs personnalisée
  Future<BiometricAuthResult> authenticateWithDetailedResult({
    required String localizedReason,
    bool biometricOnly = false,
  }) async {
    try {
      final bool success = await authenticate(
        localizedReason: localizedReason,
        biometricOnly: biometricOnly,
      );

      return BiometricAuthResult(
        success: success,
        errorType: success ? null : BiometricErrorType.userCancel,
        errorMessage:
            success ? null : 'Authentification annulée par l\'utilisateur',
      );
    } catch (e) {
      BiometricErrorType errorType;
      String errorMessage = e.toString();

      if (errorMessage.contains('NotAvailable')) {
        errorType = BiometricErrorType.notAvailable;
      } else if (errorMessage.contains('NotEnrolled')) {
        errorType = BiometricErrorType.notEnrolled;
      } else if (errorMessage.contains('LockedOut')) {
        errorType = BiometricErrorType.lockedOut;
      } else if (errorMessage.contains('NotRecognized')) {
        errorType = BiometricErrorType.notRecognized;
      } else {
        errorType = BiometricErrorType.unknown;
      }

      return BiometricAuthResult(
        success: false,
        errorType: errorType,
        errorMessage: errorMessage,
      );
    }
  }

  /// Méthode utilitaire pour vérifier rapidement les capacités biométriques
  Future<BiometricCapabilities> getBiometricCapabilities() async {
    try {
      final bool isAvailable = await isBiometricAvailable();
      final List<BiometricType> availableTypes = await getAvailableBiometrics();
      final bool isEnabled = await isBiometricEnabled();
      final String primaryType = await getPrimaryBiometricType();

      return BiometricCapabilities(
        isAvailable: isAvailable,
        isEnabled: isEnabled,
        availableTypes: availableTypes,
        primaryType: primaryType,
      );
    } catch (e) {
      return BiometricCapabilities(
        isAvailable: false,
        isEnabled: false,
        availableTypes: [],
        primaryType: 'Indisponible',
      );
    }
  }
}

/// Énumération des types d'erreurs biométriques
enum BiometricErrorType {
  notAvailable,
  notEnrolled,
  userCancel,
  systemCancel,
  lockedOut,
  permanentlyLockedOut,
  notRecognized,
  unknown,
}

/// Classe pour le résultat détaillé de l'authentification biométrique
class BiometricAuthResult {
  final bool success;
  final BiometricErrorType? errorType;
  final String? errorMessage;

  BiometricAuthResult({
    required this.success,
    this.errorType,
    this.errorMessage,
  });

  @override
  String toString() {
    return 'BiometricAuthResult(success: $success, errorType: $errorType, errorMessage: $errorMessage)';
  }
}

/// Classe pour les capacités biométriques de l'appareil
class BiometricCapabilities {
  final bool isAvailable;
  final bool isEnabled;
  final List<BiometricType> availableTypes;
  final String primaryType;

  BiometricCapabilities({
    required this.isAvailable,
    required this.isEnabled,
    required this.availableTypes,
    required this.primaryType,
  });

  @override
  String toString() {
    return 'BiometricCapabilities(isAvailable: $isAvailable, isEnabled: $isEnabled, availableTypes: $availableTypes, primaryType: $primaryType)';
  }
}

/// Extension pour des messages d'erreur localisés
extension BiometricErrorTypeExtension on BiometricErrorType {
  String get localizedMessage {
    switch (this) {
      case BiometricErrorType.notAvailable:
        return 'L\'authentification biométrique n\'est pas disponible sur cet appareil';
      case BiometricErrorType.notEnrolled:
        return 'Aucune biométrie n\'est configurée. Veuillez configurer Touch ID, Face ID ou une empreinte digitale';
      case BiometricErrorType.userCancel:
        return 'Authentification annulée par l\'utilisateur';
      case BiometricErrorType.systemCancel:
        return 'Authentification annulée par le système';
      case BiometricErrorType.lockedOut:
        return 'Trop de tentatives échouées. Veuillez réessayer plus tard';
      case BiometricErrorType.permanentlyLockedOut:
        return 'Authentification biométrique définitivement bloquée';
      case BiometricErrorType.notRecognized:
        return 'Biométrie non reconnue. Veuillez réessayer';
      case BiometricErrorType.unknown:
        return 'Une erreur inattendue s\'est produite';
    }
  }
}
