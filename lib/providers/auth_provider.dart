import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:io_reabo/exceptions/session_expired_exception.dart';
import 'package:io_reabo/models/display_package_dto.dart';
import 'package:io_reabo/models/package_details_response.dart';
import 'package:io_reabo/models/package_dto.dart';
import 'package:io_reabo/models/signin_model.dart';
import 'package:io_reabo/models/transactionDto.dart';
import 'package:io_reabo/models/user_favorite_decoder_dto.dart';
import 'package:io_reabo/models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final String hostName = '10.0.2.2:8080';
  //final String hostName = '79.137.36.125:8089';

  bool isLoading = false;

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

  Future<bool> isBiometricEnabled() async {
    String? value = await storage.read(key: 'biometricEnabled');
    return value == 'true';
  }

  Future<void> initAuth() async {
    try {
      print('🔍 AuthProvider.initAuth() - Début');

      String? oldToken = await storage.read(key: 'token');
      String? oldRefreshToken = await storage.read(key: 'refreshToken');
      String? storedPhone = await storage.read(key: 'phone');

      if (oldToken == null || oldRefreshToken == null) {
        print('❌ Pas de tokens trouvés');
        isLogged = false;
        notifyListeners();
        return;
      }

      token = oldToken;
      refreshToken = oldRefreshToken;

      // Vérifier la session mobile si on a un numéro stocké
      if (storedPhone != null) {
        final sessionActive = await hasMobileSession();
        if (!sessionActive) {
          print('⚠️ Session mobile expirée au démarrage');
          await signout();
          isLogged = false;
          return;
        }
      }

      // Vérifier si le token est encore valide
      bool tokenValid = await _isTokenValid();
      if (!tokenValid) {
        bool refreshSuccess = await _refreshToken();
        if (!refreshSuccess) {
          await signout();
          return;
        }
      }

      // Vérifier une dernière fois avec le serveur
      try {
        final response = await makeAuthenticatedRequest((token) => http.get(
              Uri.http(hostName, '/auth/getCurrentUser'),
              headers: {
                'authorization': 'Bearer $token',
                'Content-type': 'application/json'
              },
            ));

        if (response.statusCode != 200) {
          print('⚠️ Impossible de récupérer l\'utilisateur actuel');
          await signout();
          return;
        }

        // Tout est OK
        isLogged = true;
        notifyListeners();
        _initTimer();
        _initCreditTimer();

        print('✅ AuthProvider initialisé avec succès - isLogged: $isLogged');
      } catch (e) {
        print('❌ Erreur vérification utilisateur: $e');
        await signout();
        return;
      }
    } catch (e) {
      print('❌ Erreur initAuth: $e');
      await signout();
      rethrow;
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
    if (refreshToken.isEmpty) return false;

    try {
      http.Response response = await http.get(
        Uri.http(hostName, '/auth/refresh-token'),
        headers: {'authorization': 'Bearer $refreshToken'},
      );

      final Map<String, dynamic> body = json.decode(response.body);

      if (response.statusCode == 200) {
        final User user = User.fromJson(body['data']['user']);

        token = body['data']['access_token'] ?? '';
        refreshToken = body['data']['refresh_token'] ?? '';

        if (token.isNotEmpty && refreshToken.isNotEmpty) {
          await storage.write(key: 'token', value: token);
          await storage.write(key: 'refreshToken', value: refreshToken);
          await storage.write(key: 'firstName', value: user.firstName);

          notifyListeners();
          return true;
        }
      }
      return false;
    } catch (e) {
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
    // Vérifier d'abord si on a une session valide
    final userId = await getCurrentUserId();
    if (userId == null) {
      await signout();
      throw SessionExpiredException(
          'Session expirée, veuillez vous reconnecter');
    }

    if (token.isEmpty) {
      await signout();
      throw SessionExpiredException(
          'Session expirée, veuillez vous reconnecter');
    }

    int retryCount = 0;

    while (retryCount <= maxRetries) {
      try {
        final response = await requestFunction(token);

        if (response.statusCode != 401) {
          return response;
        }

        if (retryCount < maxRetries) {
          final newToken = await refreshTokenIfNeeded();
          if (newToken == null || newToken.isEmpty) {
            await signout();
            throw SessionExpiredException(
                'Session expirée, veuillez vous reconnecter');
          }
          token = newToken;
        }
      } catch (e) {
        if (e is SessionExpiredException) {
          rethrow;
        }
        if (retryCount >= maxRetries) rethrow;
      }

      retryCount++;
    }

    await signout();
    throw SessionExpiredException('Session expirée, veuillez vous reconnecter');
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
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 8), (timer) async {
      final newToken = await refreshTokenIfNeeded();
      if (newToken == null) {
        await signout();
      }
    });
  }

  Future<void> signout() async {
    try {
      print('🚪 Déconnexion en cours...');

      _creditStreamController.add({});

      bool keepBiometricTokens = false;
      String? bioEnabled = await storage.read(key: 'biometricEnabled');
      if (bioEnabled == 'true') {
        keepBiometricTokens = true;
      }

      _cancelTimer();
      _cancelCreditTimer();

      isLogged = false;
      token = '';
      refreshToken = '';
      _lastCreditData = null;

      if (keepBiometricTokens) {
        await storage.write(key: 'is_logged_out', value: 'true');
        final bioContact = await storage.read(key: 'biometric_contact');
        await storage.deleteAll();

        if (bioContact != null) {
          await storage.write(key: 'biometric_contact', value: bioContact);
        }
        await storage.write(key: 'biometricEnabled', value: 'true');
        await storage.write(key: 'is_logged_out', value: 'true');
      } else {
        await storage.deleteAll();
      }

      await clearMobileSession();
      notifyListeners();

      print('✅ Déconnexion terminée');
    } catch (e) {
      print('❌ Erreur lors de la déconnexion: $e');

      try {
        await storage.deleteAll();
        token = '';
        refreshToken = '';
        isLogged = false;
        _lastCreditData = null;
        _cancelTimer();
        _cancelCreditTimer();
        notifyListeners();
      } catch (cleanupError) {
        print('❌ Erreur critique lors du nettoyage: $cleanupError');
      }

      rethrow;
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
  Future<Map<String, dynamic>> signinWithMobileSession(String contact) async {
    try {
      print('📱 === DÉBUT CONNEXION AVEC SESSION MOBILE ===');
      print('📱 Contact: $contact');

      // 1. Vérifier d'abord si on a une session mobile locale valide
      final hasSession = await hasMobileSession();
      print('📱 Session mobile locale valide: $hasSession');

      // 2. Tenter la connexion au backend
      http.Response response = await http.post(
        Uri.http(hostName, '/auth/loginClient'),
        headers: {'Content-type': 'application/json'},
        body: json.encode({'contact': contact}),
      );

      final Map<String, dynamic> body = json.decode(response.body);

      print('📱 Réponse serveur: StatusCode=${response.statusCode}');
      print('📱 Body: ${body['message']}');

      // 3. Analyser la réponse
      if (response.statusCode == 200 && body['statusCode'] == 200) {
        // Connexion réussie
        return await _handleSuccessfulLogin(body, contact);
      } else if (response.statusCode == 401 || body['statusCode'] == 401) {
        // Session expirée ou inexistante
        return await _handleSessionExpired(body, contact);
      } else {
        // Autre erreur
        return {
          'success': false,
          'message': body['message'] ?? 'Erreur de connexion',
        };
      }
    } catch (e) {
      print('❌ Exception signinWithMobileSession: $e');
      return {
        'success': false,
        'message': 'Erreur de connexion au serveur',
      };
    }
  }

  // Gérer une connexion réussie
  Future<Map<String, dynamic>> _handleSuccessfulLogin(
      Map<String, dynamic> body, String contact) async {
    try {
      final userData = body['data']['user'];
      final sessionInfo = body['data']['sessionInfo'];

      if (userData == null) {
        return {'success': false, 'message': 'Données utilisateur manquantes'};
      }

      final User user = User.fromJson(userData);

      // Sauvegarder les tokens et infos utilisateur
      token = body['data']['access_token'] ?? '';
      refreshToken = body['data']['refresh_token'] ?? '';

      await _saveAuthData(user, contact);
      await _saveMobileSessionInfo(sessionInfo);

      isLogged = true;
      _initTimer();
      _initCreditTimer();
      notifyListeners();

      print('✅ Connexion réussie pour: ${user.firstName} ${user.lastName}');

      return {
        'success': true,
        'user': user,
        'sessionInfo': sessionInfo,
        'message': 'Connexion réussie',
      };
    } catch (e) {
      print('❌ Erreur _handleSuccessfulLogin: $e');
      return {
        'success': false,
        'message': 'Erreur lors du traitement des données'
      };
    }
  }

  // Sauvegarder les données d'authentification
  Future<void> _saveAuthData(User user, String contact) async {
    await storage.write(key: 'token', value: token);
    await storage.write(key: 'refreshToken', value: refreshToken);
    await storage.write(key: 'idUser', value: '${user.id}');
    await storage.write(key: 'firstName', value: user.firstName ?? '');
    await storage.write(key: 'lastName', value: user.lastName ?? '');
    await storage.write(key: 'phone', value: user.phone ?? contact);
    await storage.write(key: 'current_phone', value: contact);
    await storage.write(key: LAST_LOGIN_METHOD_KEY, value: 'mobile_session');
  }

  // Sauvegarder les infos de session mobile
  Future<void> _saveMobileSessionInfo(Map<String, dynamic>? sessionInfo) async {
    if (sessionInfo == null) return;

    try {
      final sessionExpiry = sessionInfo['sessionExpiry']?.toString() ??
          sessionInfo['mobileSessionExpiry']?.toString();

      if (sessionExpiry != null) {
        await storage.write(key: MOBILE_SESSION_ACTIVE_KEY, value: 'true');
        await storage.write(
            key: MOBILE_SESSION_EXPIRY_KEY, value: sessionExpiry);
        print('📅 Session mobile expire le: $sessionExpiry');
      }
    } catch (e) {
      print('❌ Erreur sauvegarde session: $e');
    }
  }

// Gérer une session expirée
  Future<Map<String, dynamic>> _handleSessionExpired(
      Map<String, dynamic> body, String contact) async {
    final data = body['data'] ?? {};
    final requiresSms = data['requiresSmsVerification'] ?? false;

    if (requiresSms) {
      // Nettoyer les anciennes données de session
      await clearMobileSession();

      return {
        'success': false,
        'requiresSmsVerification': true,
        'phoneNumber': contact,
        'sessionExpired': data['sessionExpired'] ?? false,
        'message': body['message'] ?? 'Vérification SMS requise',
      };
    }

    return {
      'success': false,
      'message': body['message'] ?? 'Non autorisé',
    };
  }

  Future<void> _saveMobileSessionData(Map<String, dynamic> sessionInfo) async {
    try {
      // Vérifier si c'est déjà une string
      final sessionExpiry = sessionInfo['sessionExpiry'] is String
          ? sessionInfo['sessionExpiry'] as String
          : (sessionInfo['sessionExpiry'] as DateTime).toIso8601String();

      await storage.write(key: 'mobile_session_active', value: 'true');
      await storage.write(key: 'mobile_session_expiry', value: sessionExpiry);

      print('✅ Session mobile sauvegardée avec clés standard');
    } catch (e) {
      print('❌ Erreur sauvegarde session mobile: $e');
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

  Future<void> _clearAllData() async {
    await storage.deleteAll();
    await _clearOldUserData();
  }

// Vérifier si la session mobile est valide
  Future<bool> hasMobileSession() async {
    try {
      final sessionActive = await storage.read(key: MOBILE_SESSION_ACTIVE_KEY);
      final sessionExpiry = await storage.read(key: MOBILE_SESSION_EXPIRY_KEY);

      if (sessionActive != 'true' || sessionExpiry == null) {
        return false;
      }

      final expiry = DateTime.parse(sessionExpiry);
      final isValid = expiry.isAfter(DateTime.now());

      if (!isValid) {
        // Session expirée, nettoyer
        await clearMobileSession();
      }

      return isValid;
    } catch (e) {
      print('❌ Erreur vérification session: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getMobileSessionInfo() async {
    try {
      String? sessionExpiry =
          await storage.read(key: MOBILE_SESSION_EXPIRY_KEY);

      sessionExpiry ??= await storage.read(key: SESSION_EXPIRY_KEY);

      sessionExpiry ??= await storage.read(key: 'sessionExpiry');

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
      return null;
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

  Future<void> _clearAuthData() async {
    print('🔒 Suppression des données d\'authentification uniquement');

    await storage.delete(key: 'token');
    await storage.delete(key: 'refreshToken');
    await storage.delete(key: 'idUser');
    await clearMobileSession();

    token = '';
    refreshToken = '';
    isLogged = false;
  }

  Future<void> debugAuthState() async {
    print('=== 🔍 DEBUG AUTH STATE ===');
    print('isLogged: $isLogged');
    print('token présent: ${token.isNotEmpty}');
    print('refreshToken présent: ${refreshToken.isNotEmpty}');

    final allData = await storage.readAll();
    print('Données stockées:');
    allData.forEach((key, value) {
      if (key.contains('token') || key.contains('Token')) {
        print('  $key: ${value.substring(0, 20)}...');
      } else {
        print('  $key: $value');
      }
    });
    print('=== FIN DEBUG ===');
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
}
