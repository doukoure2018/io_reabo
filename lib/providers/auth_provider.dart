import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:io_reabo/exceptions/session_expired_exception.dart';
import 'package:io_reabo/models/SoldeCreditsDto.dart';
import 'package:io_reabo/models/display_package_dto.dart';
import 'package:io_reabo/models/package_details_response.dart';
import 'package:io_reabo/models/package_dto.dart';
import 'package:io_reabo/models/signin_model.dart';
import 'package:io_reabo/models/transactionDto.dart';
import 'package:io_reabo/models/user_favorite_decoder_dto.dart';
import 'package:io_reabo/models/user_model.dart';
import 'package:io_reabo/service/device_info_service.dart';
import 'package:dio/dio.dart';

class AuthProvider with ChangeNotifier {
  //final String hostName = '10.0.2.2:8080';
  final String hostName = '79.137.36.125:8089';
  bool isLoading = false;

  late final Dio _dio;

  AuthProvider() {
    _configureDio();
  }

  final FlutterSecureStorage storage = const FlutterSecureStorage();
  String token = '';
  String refreshToken = '';
  bool isLogged = false;
  Timer? _timer;

  // Mutex pour éviter les rafraîchissements simultanés
  bool _isRefreshing = false;
  final List<Completer<String?>> _refreshCompleters = [];

  // Variables pour le streamBuilder
  final StreamController<Map<String, dynamic>> _creditStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get creditStream =>
      _creditStreamController.stream;
  Timer? _creditTimer;
  Map<String, dynamic>? _lastCreditData;

  // Helper pour la gestion des sessions mobiles
  static const String MOBILE_SESSION_ACTIVE_KEY = 'mobile_session_active';
  static const String MOBILE_SESSION_EXPIRY_KEY = 'mobile_session_expiry';
  static const String SESSION_ACTIVE_KEY = 'session_active';
  static const String SESSION_EXPIRY_KEY = 'session_expiry';
  static const String LAST_LOGIN_METHOD_KEY = 'last_login_method';
  static const String DEVICE_FINGERPRINT_KEY = 'device_fingerprint';
  static const String ACCESS_TOKEN_KEY = 'access_token';
  static const String REFRESH_TOKEN_KEY = 'refresh_token';
  static const String PHONE_KEY = 'phone';

  Future<bool> isBiometricEnabled() async {
    String? value = await storage.read(key: 'biometricEnabled');
    return value == 'true';
  }

  Future<void> initAuth() async {
    try {
      print('🔍 AuthProvider.initAuth() - Début');

      // Lire les tokens stockés
      String? oldToken = await storage.read(key: 'token') ??
          await storage.read(key: ACCESS_TOKEN_KEY);
      String? oldRefreshToken = await storage.read(key: 'refreshToken') ??
          await storage.read(key: REFRESH_TOKEN_KEY);
      String? storedPhone = await storage.read(key: 'phone') ??
          await storage.read(key: PHONE_KEY);

      if (oldToken == null || oldRefreshToken == null) {
        print('❌ Pas de tokens trouvés');
        isLogged = false;
        notifyListeners();
        return;
      }

      token = oldToken;
      refreshToken = oldRefreshToken;

      // Vérifier la session mobile
      if (storedPhone != null) {
        final sessionActive = await hasMobileSession();
        if (!sessionActive) {
          print('⚠️ Session mobile expirée au démarrage');
          // Ne pas faire signout() ici, juste marquer comme non connecté
          isLogged = false;
          notifyListeners();
          return;
        }
      }

      // Vérifier si le token est valide
      bool tokenValid = await _isTokenValid();
      if (!tokenValid) {
        print('⚠️ Token invalide, tentative de refresh...');
        bool refreshSuccess = await _refreshToken();
        if (!refreshSuccess) {
          print('❌ Refresh token échoué');
          isLogged = false;
          notifyListeners();
          return;
        }
      }

      // Si on arrive ici, tout est OK
      isLogged = true;
      notifyListeners();

      // Initialiser les timers seulement après validation complète
      _initTimer();
      _initCreditTimer();

      print('✅ AuthProvider initialisé avec succès - isLogged: $isLogged');
    } catch (e) {
      print('❌ Erreur initAuth: $e');
      isLogged = false;
      notifyListeners();
    }
  }

  void _initCreditTimer() {
    _creditTimer?.cancel();
    _updateUserCredit();
    _creditTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _updateUserCredit();
    });
  }

  Future<void> _updateUserCredit() async {
    try {
      final creditData = await getCurrentUserCredit();
      _lastCreditData = creditData;
      _creditStreamController.add(creditData);
    } catch (e) {
      print('Erreur mise à jour crédit: $e');
      if (_lastCreditData != null) {
        _creditStreamController.add(_lastCreditData!);
      }
    }
  }

  Future<void> refreshCredit() async {
    await _updateUserCredit();
  }

  Future<bool> _isTokenValid() async {
    if (token.isEmpty) return false;

    try {
      final response = await http.get(
        Uri.http(hostName, '/auth/refresh-token'),
        headers: {'authorization': 'Bearer $token'},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _refreshToken() async {
    if (refreshToken.isEmpty) {
      print('❌ Pas de refresh token disponible');
      return false;
    }

    try {
      print('🔄 Tentative de refresh token...');

      http.Response response = await http.get(
        Uri.http(
            hostName, '/auth/refresh/token'), // Vérifier l'endpoint correct
        headers: {'authorization': 'Bearer $refreshToken'},
      ).timeout(const Duration(seconds: 10)); // Ajouter un timeout

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);

        final newAccessToken = body['data']?['access_token'];
        final newRefreshToken = body['data']?['refresh_token'];

        if (newAccessToken != null && newRefreshToken != null) {
          // Mettre à jour les tokens
          token = newAccessToken;
          refreshToken = newRefreshToken;

          // Sauvegarder dans le storage
          await storage.write(key: 'token', value: token);
          await storage.write(key: 'refreshToken', value: refreshToken);
          await storage.write(key: ACCESS_TOKEN_KEY, value: token);
          await storage.write(key: REFRESH_TOKEN_KEY, value: refreshToken);

          print('✅ Tokens rafraîchis avec succès');
          notifyListeners();
          return true;
        }
      }

      print('❌ Échec du refresh token - Status: ${response.statusCode}');
      return false;
    } catch (e) {
      print('❌ Erreur refresh token: $e');
      return false;
    }
  }

  Future<String?> refreshTokenIfNeeded() async {
    if (_isRefreshing) {
      final completer = Completer<String?>();
      _refreshCompleters.add(completer);
      return completer.future;
    }

    _isRefreshing = true;

    try {
      bool success = await _refreshToken();

      for (final completer in _refreshCompleters) {
        completer.complete(success ? token : null);
      }
      _refreshCompleters.clear();

      return success ? token : null;
    } finally {
      _isRefreshing = false;
    }
  }

  // 7. Améliorer makeAuthenticatedRequest pour détecter les sessions expirées
  Future<http.Response> makeAuthenticatedRequest(
      Future<http.Response> Function(String token) requestFunction,
      {int maxRetries = 1}) async {
    if (token.isEmpty) {
      print('❌ Token vide, impossible de faire la requête');
      throw Exception('Token manquant');
    }

    int retryCount = 0;

    while (retryCount <= maxRetries) {
      try {
        final response = await requestFunction(token);

        // Si la réponse est OK, la retourner
        if (response.statusCode != 401) {
          return response;
        }

        // Si 401 et qu'on peut encore réessayer
        if (retryCount < maxRetries) {
          print('⚠️ 401 reçu, tentative de refresh token...');
          final newToken = await refreshTokenIfNeeded();

          if (newToken == null || newToken.isEmpty) {
            print('❌ Refresh token échoué');
            break; // Sortir de la boucle au lieu de signout immédiat
          }

          token = newToken;
        }
      } catch (e) {
        print('❌ Erreur requête: $e');
        if (retryCount >= maxRetries) {
          rethrow;
        }
      }

      retryCount++;
    }

    // Si on arrive ici, c'est qu'on a échoué
    // Ne pas faire signout automatiquement, laisser l'appelant décider
    throw Exception('Authentification échouée après $maxRetries tentatives');
  }

//  Connexion classique
  Future<dynamic> signin(SigninForm signinForm) async {
    try {
      http.Response response = await http.post(
        Uri.http(hostName, '/auth/loginClient'),
        headers: {'Content-type': 'application/json'},
        body: json.encode(signinForm.toJson()),
      );

      final Map<String, dynamic> body = json.decode(response.body);

      if (response.statusCode == 200) {
        final User user = User.fromJson(body['data']['user']);

        token = body['data']['access_token'];
        refreshToken = body['data']['refresh_token'];

        await storage.write(key: 'token', value: token);
        await storage.write(key: 'refreshToken', value: refreshToken);
        await storage.write(
            key: 'idUser', value: '${body['data']['user']['id']}');
        await storage.write(key: 'firstName', value: user.firstName);
        await storage.write(key: 'lastName', value: user.lastName);
        await storage.write(key: 'phone', value: user.phone);
        await storage.write(key: LAST_LOGIN_METHOD_KEY, value: 'classic');

        isLogged = true;
        _initTimer();
        _initCreditTimer();
        notifyListeners();

        return user;
      }
      return response;
    } catch (e) {
      rethrow;
    }
  }

  void _initTimer() {
    // Annuler l'ancien timer s'il existe
    _cancelTimer();

    // Créer un nouveau timer avec une gestion d'erreur appropriée
    _timer = Timer.periodic(const Duration(minutes: 8), (timer) async {
      try {
        print('⏰ Timer refresh token...');

        // Vérifier d'abord si on est toujours connecté
        if (!isLogged || token.isEmpty) {
          print('❌ Plus connecté, annulation du timer');
          _cancelTimer();
          return;
        }

        // Tenter le refresh
        final newToken = await refreshTokenIfNeeded();

        if (newToken == null || newToken.isEmpty) {
          print('⚠️ Refresh token échoué dans le timer');
          // Ne pas faire signout() automatiquement
          // Laisser l'utilisateur continuer si possible
        }
      } catch (e) {
        print('❌ Erreur dans le timer: $e');
        // Ne pas faire signout en cas d'erreur réseau temporaire
      }
    });
  }

  Future<void> signout() async {
    try {
      print('🚪 Déconnexion en cours...');

      // 1. Annuler les timers AVANT toute autre opération
      _cancelTimer();
      _cancelCreditTimer();

      // 2. Vérifier que le stream n'est pas fermé avant d'envoyer des données
      if (!_creditStreamController.isClosed) {
        _creditStreamController.add({});
      }

      // 3. Réinitialiser les variables d'état
      isLogged = false;
      token = '';
      refreshToken = '';
      _lastCreditData = null;

      // 4. Gérer le stockage de manière asynchrone mais sans attendre
      final storageFuture = _clearStorage();

      // 5. Notifier les listeners immédiatement
      notifyListeners();

      // 6. Attendre la fin du nettoyage du storage
      await storageFuture;

      print('✅ Déconnexion terminée');
    } catch (e) {
      print('❌ Erreur lors de la déconnexion: $e');

      // En cas d'erreur, forcer le nettoyage
      isLogged = false;
      token = '';
      refreshToken = '';
      _lastCreditData = null;

      // Forcer la notification même en cas d'erreur
      notifyListeners();

      // Ne pas relancer l'exception pour éviter les boucles
    }
  }

  // Méthode helper pour nettoyer le storage
  Future<void> _clearStorage() async {
    try {
      bool keepBiometricTokens = false;
      String? bioEnabled = await storage.read(key: 'biometricEnabled');
      if (bioEnabled == 'true') {
        keepBiometricTokens = true;
      }

      // NOUVEAU : Vérifier si on doit garder la session mobile
      bool keepMobileSession = false;
      final sessionExpiry =
          await storage.read(key: MOBILE_SESSION_EXPIRY_KEY) ??
              await storage.read(key: SESSION_EXPIRY_KEY);

      if (sessionExpiry != null) {
        try {
          final expiry = DateTime.parse(sessionExpiry);
          if (expiry.isAfter(DateTime.now())) {
            keepMobileSession = true;
            print(
                '📱 Session mobile valide trouvée - Conservation des données');
          }
        } catch (e) {
          print('❌ Erreur parsing date session: $e');
        }
      }

      if (keepBiometricTokens || keepMobileSession) {
        // Sauvegarder les données importantes avant suppression
        final savedData = <String, String>{};

        // Données biométriques
        if (keepBiometricTokens) {
          final bioContact = await storage.read(key: 'biometric_contact');
          if (bioContact != null) {
            savedData['biometric_contact'] = bioContact;
          }
          savedData['biometricEnabled'] = 'true';
          savedData['is_logged_out'] = 'true';
        }

        // Données de session mobile
        if (keepMobileSession) {
          // Sauvegarder TOUTES les données nécessaires pour la reconnexion
          final keysToPreserve = [
            MOBILE_SESSION_ACTIVE_KEY,
            MOBILE_SESSION_EXPIRY_KEY,
            SESSION_ACTIVE_KEY,
            SESSION_EXPIRY_KEY,
            PHONE_KEY,
            'phone',
            'current_phone',
            DEVICE_FINGERPRINT_KEY,
            'sessionExpiry',
            'mobileSessionExpiry',
            // Données utilisateur importantes
            'idUser',
            'firstName',
            'lastName',
            'email',
          ];

          for (final key in keysToPreserve) {
            final value = await storage.read(key: key);
            if (value != null) {
              savedData[key] = value;
            }
          }
        }

        // Effacer tout
        await storage.deleteAll();

        // Restaurer les données sauvegardées
        for (final entry in savedData.entries) {
          await storage.write(key: entry.key, value: entry.value);
        }

        print('✅ Données importantes restaurées: ${savedData.keys.join(', ')}');
      } else {
        // Pas de données à conserver, effacer tout
        await storage.deleteAll();
        print('🗑️ Toutes les données effacées');
      }

      // NE PAS appeler clearMobileSession si on veut la conserver !
      if (!keepMobileSession) {
        await clearMobileSession();
      }
    } catch (e) {
      print('❌ Erreur nettoyage storage: $e');
      // En cas d'erreur, essayer au moins d'effacer les tokens
      try {
        await storage.delete(key: 'token');
        await storage.delete(key: 'refreshToken');
        await storage.delete(key: ACCESS_TOKEN_KEY);
        await storage.delete(key: REFRESH_TOKEN_KEY);
      } catch (_) {}
    }
  }

  void _cancelCreditTimer() {
    if (_creditTimer != null && _creditTimer!.isActive) {
      _creditTimer!.cancel();
      _creditTimer = null;
    }
  }

  void _cancelTimer() {
    if (_timer != null && _timer!.isActive) {
      _timer!.cancel();
      _timer = null;
      print('⏹️ Timer annulé');
    }
  }

  @override
  void dispose() {
    _creditStreamController.close();
    _cancelTimer();
    _cancelCreditTimer();
    super.dispose();
  }

  // Méthode principale pour la connexion avec vérification de session
  Future<Map<String, dynamic>?> getMobileSessionInfo() async {
    try {
      // Vérifier toutes les variantes possibles de clés
      String? sessionExpiry =
          await storage.read(key: MOBILE_SESSION_EXPIRY_KEY) ??
              await storage.read(key: SESSION_EXPIRY_KEY) ??
              await storage.read(key: 'sessionExpiry') ??
              await storage.read(key: 'mobileSessionExpiry');

      if (sessionExpiry == null) return null;

      final expiry = DateTime.parse(sessionExpiry);
      final now = DateTime.now();

      if (expiry.isAfter(now)) {
        final daysRemaining = expiry.difference(now).inDays;
        final hoursRemaining = expiry.difference(now).inHours;

        return {
          'active': true,
          'expiry': expiry,
          'daysRemaining': daysRemaining,
          'hoursRemaining': hoursRemaining,
          'expiringSoon': daysRemaining <= 2,
        };
      }
      return null;
    } catch (e) {
      print('❌ Erreur getMobileSessionInfo: $e');
      return null;
    }
  }

  // NOUVELLE MÉTHODE : Login avec session mobile et détection d'appareil
  // Améliorer signinWithMobileSession avec timeout et vérification de connexion :
  Future<Map<String, dynamic>> signinWithMobileSession(String contact) async {
    try {
      isLoading = true;
      notifyListeners();

      print('📱 Tentative connexion pour: $contact');

      // Récupérer les infos de l'appareil
      final deviceInfo = await DeviceInfoService.getDeviceInfo();
      final currentFingerprint = _createFingerprint(deviceInfo);

      print('🔄 Appel API loginClient...');
      print('📱 Device ID: ${deviceInfo['deviceId']}');
      print('📱 Fingerprint: $currentFingerprint');

      // Faire l'appel API
      Response? response;

      try {
        response = await _dio.post(
          '/auth/loginClient',
          data: {
            'contact': contact,
            'deviceId': deviceInfo['deviceId'] ?? 'unknown',
            'deviceModel': deviceInfo['deviceModel'] ?? 'unknown',
            'platform': deviceInfo['platform'] ?? 'unknown',
            'appVersion': deviceInfo['appVersion'] ?? '1.0.0',
          },
        );
      } on DioException catch (dioError) {
        // Si DioException avec une réponse 401, la traiter
        if (dioError.response?.statusCode == 401) {
          response = dioError.response;
        } else {
          // Autres erreurs Dio
          throw dioError;
        }
      }

      print('📥 Response status: ${response?.statusCode}');

      // Traiter la réponse selon le code
      if (response != null && response.statusCode == 200) {
        // Connexion réussie
        return _handleSuccessfulLogin(response, contact, currentFingerprint);
      } else if (response != null && response.statusCode == 401) {
        // 401 = Session expirée ou nouvel appareil
        print('⚠️ 401 reçu - Analyse de la raison...');

        // Analyser la réponse pour déterminer la raison
        String verificationReason = 'session_expired';
        String message = 'Vérification SMS requise';

        if (response.data is Map) {
          final responseData = response.data as Map<String, dynamic>;
          final backendMessage =
              (responseData['message'] ?? '').toString().toLowerCase();

          // Détecter si c'est un nouvel appareil
          if (backendMessage.contains('nouvel appareil') ||
              backendMessage.contains('new device') ||
              backendMessage.contains('nouveau') ||
              backendMessage.contains('différent')) {
            verificationReason = 'new_device';
            message = 'Nouvel appareil détecté - Vérification SMS requise';
          } else if (backendMessage.contains('session') ||
              backendMessage.contains('expir')) {
            verificationReason = 'session_expired';
            message = 'Session expirée - Vérification SMS requise';
          }

          // Si le backend indique explicitement la raison
          if (responseData['data'] is Map) {
            final data = responseData['data'] as Map<String, dynamic>;
            if (data['verificationReason'] != null) {
              verificationReason = data['verificationReason'];
            }
          }
        }

        print('📱 Raison 401: $verificationReason');

        return {
          'success': false,
          'requiresSmsVerification': true,
          'verificationReason': verificationReason,
          'message': message,
          'statusCode': 401,
          'phoneNumber': contact,
        };
      } else if (response != null && response.statusCode == 400) {
        // 400 = Numéro non enregistré ou erreur de validation
        return {
          'success': false,
          'message': response.data is Map
              ? (response.data['message'] ?? 'Numéro non enregistré')
              : 'Numéro non enregistré',
          'statusCode': 400,
        };
      } else {
        // Autre code de statut
        return {
          'success': false,
          'message': 'Erreur serveur (${response?.statusCode ?? 'inconnu'})',
          'statusCode': response?.statusCode ?? 0,
        };
      }
    } on DioException catch (e) {
      print('❌ DioException: ${e.type}');

      // Timeouts
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return {
          'success': false,
          'message':
              'La connexion prend trop de temps. Vérifiez votre connexion internet.',
          'statusCode': 0,
        };
      }

      // Erreur de connexion
      if (e.type == DioExceptionType.connectionError) {
        return {
          'success': false,
          'message': 'Impossible de se connecter au serveur.',
          'statusCode': 0,
        };
      }

      // Autres erreurs
      return {
        'success': false,
        'message': 'Erreur: ${e.message ?? "Erreur inconnue"}',
        'statusCode': 0,
      };
    } catch (e) {
      print('❌ Erreur générale: $e');
      return {
        'success': false,
        'message': 'Erreur technique',
        'statusCode': 0,
      };
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Méthode helper pour gérer une connexion réussie
  Map<String, dynamic> _handleSuccessfulLogin(
    Response response,
    String contact,
    String fingerprint,
  ) {
    try {
      final data = response.data['data'];

      if (data == null || data['access_token'] == null) {
        return {
          'success': false,
          'message': 'Réponse invalide du serveur',
        };
      }

      // Mettre à jour les tokens
      token = data['access_token'];
      refreshToken = data['refresh_token'];

      // Sauvegarder tout de manière asynchrone
      _saveAllLoginData(data, contact, fingerprint);

      // Mettre à jour l'état
      isLogged = true;
      _dio.options.headers['Authorization'] = 'Bearer $token';

      // Démarrer les timers
      initTimers();
      notifyListeners();

      return {
        'success': true,
        'data': data,
        'user': data['user'],
      };
    } catch (e) {
      print('❌ Erreur traitement réponse: $e');
      return {
        'success': false,
        'message': 'Erreur lors du traitement de la réponse',
      };
    }
  }

  // Sauvegarder toutes les données de connexion
  Future<void> _saveAllLoginData(
    Map<String, dynamic> data,
    String contact,
    String fingerprint,
  ) async {
    try {
      // Tokens
      await storage.write(key: 'token', value: token);
      await storage.write(key: 'refreshToken', value: refreshToken);
      await storage.write(key: ACCESS_TOKEN_KEY, value: token);
      await storage.write(key: REFRESH_TOKEN_KEY, value: refreshToken);

      // Infos utilisateur
      if (data['user'] != null) {
        final user = data['user'];
        await storage.write(key: 'idUser', value: user['id'].toString());
        await storage.write(key: 'firstName', value: user['firstName'] ?? '');
        await storage.write(key: 'lastName', value: user['lastName'] ?? '');
        await storage.write(key: 'email', value: user['email'] ?? '');
      }

      // Téléphone
      await storage.write(key: 'phone', value: contact);
      await storage.write(key: PHONE_KEY, value: contact);

      // Session mobile
      if (data['sessionInfo'] != null || data['mobileSession'] != null) {
        final sessionInfo = data['sessionInfo'] ?? data['mobileSession'] ?? {};
        final sessionExpiry = sessionInfo['sessionExpiry'] ??
            sessionInfo['expiry'] ??
            DateTime.now().add(const Duration(days: 10)).toIso8601String();

        await storage.write(
            key: MOBILE_SESSION_EXPIRY_KEY, value: sessionExpiry);
        await storage.write(key: SESSION_EXPIRY_KEY, value: sessionExpiry);
        await storage.write(key: MOBILE_SESSION_ACTIVE_KEY, value: 'true');
        await storage.write(key: SESSION_ACTIVE_KEY, value: 'true');
      }

      // Device fingerprint
      await storage.write(key: DEVICE_FINGERPRINT_KEY, value: fingerprint);

      // Méthode de login
      await storage.write(key: LAST_LOGIN_METHOD_KEY, value: 'mobile_session');

      print('✅ Toutes les données de connexion sauvegardées');
    } catch (e) {
      print('❌ Erreur sauvegarde données: $e');
    }
  }

  // Méthode helper pour gérer une réponse 200 réussie
  Map<String, dynamic> _handleSuccessResponse(
      Response response, String contact, String fingerprint) {
    try {
      final data = response.data['data'];

      if (data == null || data['access_token'] == null) {
        return {
          'success': false,
          'message': 'Réponse invalide du serveur',
        };
      }

      // Sauvegarder de manière asynchrone sans await pour éviter les blocages
      _saveLoginData(
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
        phone: contact,
        sessionExpiry: data['sessionInfo']?['sessionExpiry'],
        deviceFingerprint: fingerprint,
      ).then((_) {
        print('✅ Données de connexion sauvegardées');
      }).catchError((e) {
        print('❌ Erreur sauvegarde: $e');
      });

      if (data['user'] != null) {
        _saveUserData(data).then((_) {
          print('✅ Données utilisateur sauvegardées');
        }).catchError((e) {
          print('❌ Erreur sauvegarde user: $e');
        });
      }

      isLogged = true;
      token = data['access_token'];
      refreshToken = data['refresh_token'];
      _dio.options.headers['Authorization'] = 'Bearer ${data['access_token']}';

      initTimers();
      notifyListeners();

      return {
        'success': true,
        'data': data,
        'user': data['user'],
      };
    } catch (e) {
      print('❌ Erreur traitement réponse: $e');
      return {
        'success': false,
        'message': 'Erreur lors du traitement de la réponse',
      };
    }
  }

  // Méthode helper pour gérer les réponses 401
  Future<Map<String, dynamic>> _handle401Response(
      dynamic response, String contact, String currentFingerprint) async {
    print('⚠️ Gestion erreur 401');

    // Extraire les données de la réponse
    dynamic responseData;
    if (response is Response) {
      responseData = response.data;
    } else {
      responseData = response;
    }

    String verificationReason = 'session_expired';
    String message = 'Vérification SMS requise';

    // Vérifier si c'est un nouvel appareil
    if (currentFingerprint.isNotEmpty) {
      final storedFingerprint = await storage.read(key: DEVICE_FINGERPRINT_KEY);
      if (storedFingerprint != null &&
          storedFingerprint != currentFingerprint) {
        verificationReason = 'new_device';
        message = 'Nouvel appareil détecté - Vérification SMS requise';
      }
    }

    // Vérifier le message du backend
    if (responseData is Map && responseData['message'] != null) {
      String backendMessage = responseData['message'].toString();
      if (backendMessage.toLowerCase().contains('nouvel appareil') ||
          backendMessage.toLowerCase().contains('new device')) {
        verificationReason = 'new_device';
        message = backendMessage;
      }
    }

    return {
      'success': false,
      'requiresSmsVerification': true,
      'verificationReason': verificationReason,
      'sessionExpired': !await hasMobileSession(),
      'message': message,
      'statusCode': 401,
      'phoneNumber': contact,
    };
  }

// Méthode helper pour normaliser les numéros de téléphone
  String _normalizePhoneNumber(String phone) {
    // Enlever tous les caractères non numériques
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');

    // Si le numéro commence par 224, l'enlever
    if (cleaned.startsWith('224')) {
      cleaned = cleaned.substring(3);
    }

    // Si le numéro a plus de 9 chiffres, prendre les 9 derniers
    if (cleaned.length > 9) {
      cleaned = cleaned.substring(cleaned.length - 9);
    }

    return cleaned;
  }

  void _configureDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'http://79.137.36.125:8089',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        // NE PAS valider automatiquement - on veut gérer nous-mêmes
        validateStatus: (status) => true,
        receiveDataWhenStatusError: true,
      ),
    );

    // Interceptor amélioré
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          print('🔵 Request: ${options.method} ${options.path}');
          print('📦 Headers: ${options.headers}');
          print('📦 Data: ${options.data}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          print('🟢 Response: ${response.statusCode}');
          print('📦 Data: ${response.data}');

          // Si c'est un 401, on veut le traiter comme une réponse normale
          if (response.statusCode == 401) {
            print('⚠️ 401 détecté - Traitement spécial');
          }

          handler.next(response);
        },
        onError: (DioException error, ErrorInterceptorHandler handler) {
          print('🔴 Error Type: ${error.type}');
          print('🔴 Error Message: ${error.message}');
          print('🔴 Response Status: ${error.response?.statusCode}');
          print('🔴 Response Data: ${error.response?.data}');

          // NE PAS transformer les erreurs 401 en réponses
          // Laisser le code les gérer
          handler.next(error);
        },
      ),
    );
  }

  Future<bool> _checkConnectivity() async {
    try {
      // Faire un simple ping au serveur
      final response = await _dio
          .get(
            '/actuator/health',
            options: Options(
              sendTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5),
            ),
          )
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print('❌ Serveur non accessible: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> signinWithMobileSessionHttp(
      String contact) async {
    try {
      isLoading = true;
      notifyListeners();

      // Récupérer les infos de l'appareil
      final deviceInfo = await DeviceInfoService.getDeviceInfo();
      final currentFingerprint = _createFingerprint(deviceInfo);

      print('📱 Tentative connexion HTTP pour: $contact');

      // Créer la requête
      final requestData = {
        'contact': contact,
        'deviceId': deviceInfo['deviceId'] ?? 'unknown',
        'deviceModel': deviceInfo['deviceModel'] ?? 'unknown',
        'platform': deviceInfo['platform'] ?? 'unknown',
        'appVersion': deviceInfo['appVersion'] ?? '1.0.0',
      };

      // Faire l'appel avec http au lieu de Dio
      final response = await http
          .post(
            Uri.parse('http://79.137.36.125:8089/auth/loginClient'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode(requestData),
          )
          .timeout(const Duration(seconds: 30));

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');

      final responseData = json.decode(response.body);

      // Gérer selon le status code
      if (response.statusCode == 200) {
        // Connexion réussie
        final data = responseData['data'] ?? {};

        if (data['access_token'] != null) {
          await _saveLoginData(
            accessToken: data['access_token'],
            refreshToken: data['refresh_token'],
            phone: contact,
            sessionExpiry: data['sessionInfo']?['sessionExpiry'],
            deviceFingerprint: currentFingerprint,
          );

          if (data['user'] != null) {
            await _saveUserData(data);
          }

          isLogged = true;
          token = data['access_token'];
          refreshToken = data['refresh_token'];

          initTimers();
          notifyListeners();

          return {
            'success': true,
            'data': data,
            'user': data['user'],
          };
        }
      } else if (response.statusCode == 401) {
        // Nouvel appareil ou session expirée
        print('⚠️ 401 - Vérification SMS requise');

        // Déterminer si c'est un nouvel appareil
        String verificationReason = 'session_expired';
        if (currentFingerprint.isNotEmpty) {
          final storedFingerprint =
              await storage.read(key: DEVICE_FINGERPRINT_KEY);
          if (storedFingerprint != null &&
              storedFingerprint != currentFingerprint) {
            verificationReason = 'new_device';
          }
        }

        return {
          'success': false,
          'requiresSmsVerification': true,
          'verificationReason': verificationReason,
          'message': responseData['message'] ?? 'Vérification SMS requise',
          'statusCode': 401,
          'phoneNumber': contact,
        };
      } else if (response.statusCode == 400) {
        // Numéro non enregistré
        return {
          'success': false,
          'message': responseData['message'] ?? 'Numéro non enregistré',
          'statusCode': 400,
        };
      }

      // Autre erreur
      return {
        'success': false,
        'message': 'Erreur serveur (${response.statusCode})',
        'statusCode': response.statusCode,
      };
    } catch (e) {
      print('❌ Erreur connexion: $e');

      // En cas d'erreur réseau ou timeout, proposer la vérification SMS
      if (e.toString().contains('401')) {
        return {
          'success': false,
          'requiresSmsVerification': true,
          'verificationReason': 'new_device',
          'message': 'Vérification SMS requise',
          'statusCode': 401,
          'phoneNumber': contact,
        };
      }

      return {
        'success': false,
        'message': 'Erreur de connexion. Vérifiez votre connexion internet.',
        'error': e.toString(),
      };
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveMobileSession(String phone, DateTime expiry) async {
    await storage.write(key: MOBILE_SESSION_ACTIVE_KEY, value: 'true');
    await storage.write(
        key: MOBILE_SESSION_EXPIRY_KEY, value: expiry.toIso8601String());
    await storage.write(key: PHONE_KEY, value: phone);
  }

  // Créer un fingerprint unique pour l'appareil
  String _createFingerprint(Map<String, String> deviceInfo) {
    final dataToHash =
        '${deviceInfo['deviceId']}_${deviceInfo['platform']}_${deviceInfo['deviceModel']}';

    try {
      final bytes = utf8.encode(dataToHash);
      final digest = sha256.convert(bytes);
      return base64.encode(digest.bytes);
    } catch (e) {
      print('⚠️ Erreur création fingerprint, utilisation fallback');
      return dataToHash; // Fallback si erreur
    }
  }

  // Sauvegarder toutes les données de connexion
  Future<void> _saveLoginData({
    required String accessToken,
    required String refreshToken,
    required String phone,
    String? sessionExpiry,
    required String deviceFingerprint,
  }) async {
    try {
      // Sauvegarder les tokens
      await storage.write(key: ACCESS_TOKEN_KEY, value: accessToken);
      await storage.write(key: REFRESH_TOKEN_KEY, value: refreshToken);

      // Mettre à jour les variables locales
      token = accessToken;
      refreshToken = refreshToken;

      // Sauvegarder les infos utilisateur
      await storage.write(key: PHONE_KEY, value: phone);
      await storage.write(key: 'current_phone', value: phone);

      // Sauvegarder le fingerprint device
      await storage.write(
          key: DEVICE_FINGERPRINT_KEY, value: deviceFingerprint);

      // Marquer la session comme active
      await storage.write(key: MOBILE_SESSION_ACTIVE_KEY, value: 'true');
      await storage.write(key: SESSION_ACTIVE_KEY, value: 'true');

      // Sauvegarder l'expiration de session
      if (sessionExpiry != null) {
        // Sauvegarder avec toutes les variantes de clés pour compatibilité
        await storage.write(
            key: MOBILE_SESSION_EXPIRY_KEY, value: sessionExpiry.toString());
        await storage.write(
            key: SESSION_EXPIRY_KEY, value: sessionExpiry.toString());
        await storage.write(
            key: 'sessionExpiry', value: sessionExpiry.toString());
      } else {
        // Si pas reçu du serveur, créer une expiry de 10 jours
        final expiry = DateTime.now().add(const Duration(days: 10));
        final expiryString = expiry.toIso8601String();

        await storage.write(
            key: MOBILE_SESSION_EXPIRY_KEY, value: expiryString);
        await storage.write(key: SESSION_EXPIRY_KEY, value: expiryString);
        await storage.write(key: 'sessionExpiry', value: expiryString);
      }

      // Sauvegarder la méthode de login
      await storage.write(key: LAST_LOGIN_METHOD_KEY, value: 'mobile_session');

      print('✅ Données de connexion sauvegardées avec succès');
    } catch (e) {
      print('❌ Erreur sauvegarde données connexion: $e');
      // Ne pas faire échouer la connexion si la sauvegarde échoue partiellement
    }
  }

  // Méthode pour gérer les données utilisateur après connexion réussie
  Future<void> _saveUserData(Map<String, dynamic> userData) async {
    try {
      if (userData['user'] != null) {
        final user = userData['user'];

        // Sauvegarder les infos utilisateur
        await storage.write(key: 'idUser', value: user['id'].toString());

        if (user['firstName'] != null) {
          await storage.write(key: 'firstName', value: user['firstName']);
        }

        if (user['lastName'] != null) {
          await storage.write(key: 'lastName', value: user['lastName']);
        }

        if (user['email'] != null) {
          await storage.write(key: 'email', value: user['email']);
        }

        print('✅ Données utilisateur sauvegardées');
      }
    } catch (e) {
      print('❌ Erreur sauvegarde données utilisateur: $e');
    }
  }

  Future<void> _clearOldUserData() async {
    _cancelTimer();
    _cancelCreditTimer();
    token = '';
    refreshToken = '';
    isLogged = false;
    _lastCreditData = null;
  }

// Vérifier si la session mobile est valide
  Future<bool> hasMobileSession() async {
    try {
      // Vérifier l'expiration de session
      final sessionExpiry =
          await storage.read(key: MOBILE_SESSION_EXPIRY_KEY) ??
              await storage.read(key: SESSION_EXPIRY_KEY) ??
              await storage.read(key: 'sessionExpiry') ??
              await storage.read(key: 'mobileSessionExpiry');

      if (sessionExpiry == null) {
        print('❌ Pas de date d\'expiration de session trouvée');
        return false;
      }

      final expiry = DateTime.parse(sessionExpiry);
      final now = DateTime.now();

      // La session est valide si elle n'est pas expirée
      final isValid = expiry.isAfter(now);

      if (!isValid) {
        print('⚠️ Session mobile expirée: $expiry vs $now');
      } else {
        final daysRemaining = expiry.difference(now).inDays;
        print('✅ Session mobile valide - Expire dans $daysRemaining jours');
      }

      return isValid;
    } catch (e) {
      print('❌ Erreur hasMobileSession: $e');
      return false;
    }
  }

  Future<void> clearMobileSession() async {
    // Effacer TOUTES les variantes possibles des clés
    final keysToDelete = [
      MOBILE_SESSION_ACTIVE_KEY,
      MOBILE_SESSION_EXPIRY_KEY,
      SESSION_ACTIVE_KEY,
      SESSION_EXPIRY_KEY,
      'mobileSessionActive',
      'sessionExpiry',
    ];

    for (final key in keysToDelete) {
      await storage.delete(key: key);
    }
  }

  // Toutes les autres méthodes (packages, transactions, etc.) restent identiques
  Future<List<PackageDto>> getAllPackages() async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.get(
            Uri.http(hostName, '/auth/allPackages'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> packagesJson = body['data']['packages'] ?? [];
        return packagesJson.map((json) => PackageDto.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load packages: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<PackageDetailsResponse> getPackagesById(String packageId) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.get(
            Uri.http(hostName, '/auth/packages/$packageId/structured'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final Map<String, dynamic> packageDetailsJson =
            body['data']['packageDetails'] ?? {};
        return PackageDetailsResponse.fromJson(packageDetailsJson);
      } else {
        throw Exception(
            'Failed to load package details: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DisplayPackageDto>> getPackageDisplayList(
      String packageId) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.get(
            Uri.http(hostName, '/auth/packages/$packageId'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> displayPackagesJson =
            body['data']['displayPackages'] ?? [];
        return displayPackagesJson
            .map((json) => DisplayPackageDto.fromJson(json))
            .toList();
      } else {
        throw Exception(
            'Failed to load package details: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addUserFavoriteDecoder(
      UserFavoriteDecoderDto favoriteDecoder) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.post(
            Uri.http(hostName, '/auth/addUserFavoriteDecoder'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
            body: json.encode(favoriteDecoder.toJson()),
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        int internalStatusCode = body['statusCode'] ?? 0;
        String message = body['message'] ?? '';

        if (internalStatusCode >= 200 && internalStatusCode < 300) {
          notifyListeners();
        } else {
          throw Exception('Operation failed: $message');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<List<UserFavoriteDecoderDto>> getFavoriteDecoders(int userId) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.get(
            Uri.http(hostName, '/auth/favoriteDecoder/$userId'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> favoritesJson = body['data']['listFavorite'] ?? [];
        return favoritesJson
            .map((json) => UserFavoriteDecoderDto.fromJson(json))
            .toList();
      } else {
        throw Exception(
            'Failed to load favorite decoders: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

// 2. Modifier getCurrentUserId pour ne pas lancer d'exception
  Future<int?> getCurrentUserId() async {
    try {
      String? userIdString = await storage.read(key: 'idUser');
      if (userIdString != null) {
        return int.tryParse(userIdString);
      }
      return null;
    } catch (e) {
      print('❌ Erreur lecture userId: $e');
      return null;
    }
  }

  // 4. Modifier getCurrentUserFavoriteDecoders avec gestion d'expiration
  Future<List<UserFavoriteDecoderDto>> getCurrentUserFavoriteDecoders() async {
    try {
      int? userId = await getCurrentUserId();
      if (userId != null) {
        return getFavoriteDecoders(userId);
      } else {
        print('⚠️ Session expirée - déconnexion automatique');
        await signout();
        throw SessionExpiredException(
            'Session expirée, veuillez vous reconnecter');
      }
    } on SessionExpiredException {
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<UserFavoriteDecoderDto>> removeUserFavoriteDecoder(
      int userId, String decoderNumber) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.delete(
            Uri.http(hostName, '/auth/removeDecoder/$decoderNumber/$userId'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> favoritesJson = body['data']['listFavorite'] ?? [];
        return favoritesJson
            .map((json) => UserFavoriteDecoderDto.fromJson(json))
            .toList();
      } else {
        throw Exception(
            'Failed to remove favorite decoder: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  // 5. Modifier removeCurrentUserFavoriteDecoder
  Future<List<UserFavoriteDecoderDto>> removeCurrentUserFavoriteDecoder(
      String decoderNumber) async {
    try {
      int? userId = await getCurrentUserId();
      if (userId != null) {
        return removeUserFavoriteDecoder(userId, decoderNumber);
      } else {
        print('⚠️ Session expirée - déconnexion automatique');
        await signout();
        throw SessionExpiredException(
            'Session expirée, veuillez vous reconnecter');
      }
    } on SessionExpiredException {
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addTransaction(TransactionDto transactionDto) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.post(
            Uri.http(hostName, '/auth/addTransactions'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
            body: json.encode(transactionDto.toJson()),
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        int internalStatusCode = body['statusCode'] ?? 0;
        String message = body['message'] ?? '';

        if (internalStatusCode >= 200 && internalStatusCode < 300) {
          print('✅ Transaction added successfully: $message');
          notifyListeners();
        } else {
          print('❌ Error adding transaction: $message');
          throw Exception('Transaction failed');
        }
      } else {
        throw Exception('HTTP Error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error adding transaction: $e');
      rethrow;
    }
  }

  // 3. Modifier getAllTransactions avec gestion d'expiration
  Future<List<TransactionDto>> getAllTransactions() async {
    try {
      int? userId = await getCurrentUserId();
      if (userId == null) {
        print('⚠️ Session expirée - déconnexion automatique');
        await signout();
        throw SessionExpiredException(
            'Session expirée, veuillez vous reconnecter');
      }

      final response = await makeAuthenticatedRequest((token) => http.get(
            Uri.http(hostName, '/auth/allTransactions/$userId'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> transactionsJson =
            body['data']['transactions'] ?? [];
        return transactionsJson
            .map((json) => TransactionDto.fromJson(json))
            .toList();
      } else {
        throw Exception('Failed to load transactions: ${response.statusCode}');
      }
    } on SessionExpiredException {
      rethrow; // Propager l'exception de session
    } catch (e) {
      print('Error getting all transactions: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> processReabonnement({
    required String numAbonne,
    required String offre,
    required String duree,
    required String option,
  }) async {
    try {
      final reabonnementRequest = {
        'numAbonne': numAbonne,
        'offre': offre,
        'duree': duree,
        'option': option,
      };

      final response = await makeAuthenticatedRequest((token) => http.post(
            Uri.http(hostName, '/securecanal/reabonnement'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
            body: json.encode(reabonnementRequest),
          ));

      final Map<String, dynamic> body = json.decode(response.body);
      final String message = (body['message'] ?? '').toString().toLowerCase();
      final String resultat =
          (body['data']?['resultat'] ?? '').toString().toLowerCase();

      final bool isError =
          message.contains('erreur') || resultat.contains('erreur');

      if (response.statusCode == 201 && !isError) {
        return {
          'success': true,
          'message': body['message'] ?? 'Réabonnement effectué avec succès',
          'data': body['data'],
          'statusCode': body['statusCode']
        };
      } else {
        return {
          'success': false,
          'message': body['message'] ??
              body['data']?['resultat'] ??
              'Erreur lors du réabonnement',
          'data': body['data'],
          'statusCode': body['statusCode'] ?? response.statusCode
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
        'statusCode': 500
      };
    }
  }

  Future<Map<String, dynamic>?> checkDecoderInfos(String decoderNumber) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.post(
            Uri.http(hostName, '/securecanal/check-decoder'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/x-www-form-urlencoded',
            },
            body: {'numAbonne': decoderNumber},
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        if (body['existe'] == true || body['existe'] == 'true') {
          return body;
        } else {
          return null;
        }
      } else {
        throw Exception("Erreur serveur: ${response.statusCode}");
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Get Current User Credit
  Future<Map<String, dynamic>> getUserCredit(int userId) async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.get(
            Uri.http(hostName, '/securecanal/credits/user/$userId'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        return body['data']['solde'] ?? {};
      } else {
        throw Exception('Failed to load user credit: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting user credit: $e');
      rethrow;
    }
  }

  // 6. Modifier getCurrentUserCredit
  Future<Map<String, dynamic>> getCurrentUserCredit() async {
    try {
      int? userId = await getCurrentUserId();
      if (userId != null) {
        return getUserCredit(userId);
      } else {
        print('⚠️ Session expirée - déconnexion automatique');
        await signout();
        return {}; // Retourner un objet vide au lieu de lancer une exception
      }
    } catch (e) {
      print('❌ Erreur récupération crédit: $e');
      return {}; // Retourner un objet vide en cas d'erreur
    }
  }

  // 1. Ajouter une méthode pour vérifier si l'utilisateur est connecté de manière sécurisée
  Future<bool> checkUserSession() async {
    try {
      final userId = await getCurrentUserId();
      final token = await storage.read(key: 'token');

      if (userId == null || token == null || token.isEmpty) {
        // Session expirée ou invalide
        await signout();
        return false;
      }

      return true;
    } catch (e) {
      await signout();
      return false;
    }
  }

  // Dans la classe AuthProvider
  Future<List<SoldeCreditsDto>> getCreditHistory() async {
    try {
      final response = await makeAuthenticatedRequest((token) => http.get(
            Uri.http(hostName, '/securecanal/historiqueCreditByUser'),
            headers: {
              'authorization': 'Bearer $token',
              'Content-type': 'application/json'
            },
          ));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final List<dynamic> creditsJson = body['data']['soldeCredits'] ?? [];
        return creditsJson
            .map((json) => SoldeCreditsDto.fromJson(json))
            .toList();
      } else {
        throw Exception(
            'Failed to load credit history: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting credit history: $e');
      rethrow;
    }
  }

  // Méthode pour se déconnecter
  Future<void> logout() async {
    await storage.deleteAll();
    isLogged = false;
    _dio.options.headers.remove('Authorization');
    notifyListeners();
  }

  void initTimers() {
    _initTimer();
    _initCreditTimer();
  }

  void cancelTimers() {
    _cancelTimer();
    _cancelCreditTimer();
  }
}
