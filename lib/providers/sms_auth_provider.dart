import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:io_reabo/models/sMSVerificationData_model.dart';
import 'package:io_reabo/models/smsResult.dart';
import 'package:io_reabo/models/user_model.dart';
import 'package:io_reabo/providers/auth_provider.dart';

class SMSAuthProvider with ChangeNotifier {
  final String hostName = '10.0.2.2:8080';
  //final String hostName = '79.137.36.125:8089';

  bool isLoading = false;
  final FlutterSecureStorage storage = const FlutterSecureStorage();
  String token = '';
  String refreshToken = '';
  bool isLogged = false;
  Timer? _timer;

  // Gestion des sessions de vérification SMS
  Map<String, SMSVerificationData> _activeVerifications = {};
  Timer? _cleanupTimer;

  // Configuration SMS
  final int _codeExpiryMinutes = 10;
  final int _resendCooldownSeconds = 60;

  // Référence à AuthProvider pour la synchronisation
  AuthProvider? _authProvider;

  // Sécurité renforcée
  bool _isRefreshing = false;
  final List<Completer<String?>> _refreshCompleters = [];
  String? _deviceId;
  String? _verifiedPhone;

  // Clés standardisées pour la session mobile
  static const String MOBILE_SESSION_ACTIVE_KEY = 'mobile_session_active';
  static const String MOBILE_SESSION_EXPIRY_KEY = 'mobile_session_expiry';
  static const String SESSION_ACTIVE_KEY = 'session_active';
  static const String SESSION_EXPIRY_KEY = 'session_expiry';
  static const String LAST_LOGIN_METHOD_KEY = 'last_login_method';

  // ✅ Méthode améliorée setAuthProvider pour éviter les appels multiples
  void setAuthProvider(AuthProvider authProvider) {
    if (_authProvider == authProvider) {
      // Même référence, pas besoin de refaire l'injection
      return;
    }

    print('🔗 AuthProvider injecté dans SMSAuthProvider');
    _authProvider = authProvider;

    // ✅ Synchroniser immédiatement si SMSAuthProvider est déjà connecté
    if (isLogged && !isSyncedWithAuthProvider) {
      // Faire la sync de façon asynchrone pour éviter les blocages
      Future.microtask(() => syncWithAuthProvider());
    }
  }

  // ✅ Méthode pour vérifier l'état de synchronisation
  bool get isSyncedWithAuthProvider {
    if (_authProvider == null) return false;

    return _authProvider!.isLogged &&
        _authProvider!.token == token &&
        _authProvider!.refreshToken == refreshToken;
  }

  // 3. Améliorer syncWithAuthProvider
  // ✅ Méthode syncWithAuthProvider améliorée et stable
  Future<void> syncWithAuthProvider() async {
    if (_authProvider == null) {
      print('❌ AuthProvider non disponible pour synchronisation');
      return;
    }

    if (!isLogged || token.isEmpty || refreshToken.isEmpty) {
      print('❌ SMSAuthProvider pas connecté - sync impossible');
      print('   - isLogged: $isLogged');
      print('   - token présent: ${token.isNotEmpty}');
      print('   - refreshToken présent: ${refreshToken.isNotEmpty}');
      return;
    }

    try {
      print('🔄 Début synchronisation SMSAuthProvider -> AuthProvider');

      // ✅ IMPORTANT : Éviter les boucles de notifications
      final bool wasAuthProviderLogged = _authProvider!.isLogged;

      // Copier les données d'authentification
      _authProvider!.token = token;
      _authProvider!.refreshToken = refreshToken;
      _authProvider!.isLogged = true;

      // ✅ Ne notifier QUE si l'état a changé
      if (!wasAuthProviderLogged) {
        print('📢 Notification AuthProvider du changement d\'état');
        _authProvider!.notifyListeners();
      }

      // ✅ Initialiser les timers SEULEMENT si AuthProvider n'était pas connecté
      if (!wasAuthProviderLogged) {
        print('⏰ Initialisation des timers AuthProvider');
        try {
          // Accès direct aux méthodes privées via réflexion n'est pas recommandé
          // Au lieu de cela, on va recréer la logique nécessaire

          // Si AuthProvider a une méthode publique pour initialiser les timers, l'utiliser
          // Sinon, on laisse AuthProvider s'auto-initialiser via ses mécanismes internes

          print('✅ AuthProvider synchronisé et prêt');
        } catch (e) {
          print('⚠️ Erreur initialisation timers AuthProvider: $e');
          // Ce n'est pas critique, AuthProvider peut fonctionner sans
        }
      }

      print('✅ Synchronisation terminée avec succès');
      print('📊 États après sync:');
      print('   - AuthProvider.isLogged: ${_authProvider!.isLogged}');
      print(
          '   - AuthProvider.token présent: ${_authProvider!.token.isNotEmpty}');
      print('   - SMSAuthProvider.isLogged: $isLogged');
    } catch (e) {
      print('❌ Erreur synchronisation: $e');
      // Ne pas relancer l'erreur pour éviter de casser le flow
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cleanupTimer?.cancel();
    super.dispose();
  }

  Future<void> initAuth() async {
    try {
      print('🔍 SMSAuthProvider.initAuth() - Début');

      await _initializeDeviceId();

      String? oldToken = await storage.read(key: 'token');
      String? oldRefreshToken = await storage.read(key: 'refreshToken');
      String? storedDeviceId = await storage.read(key: 'device_id');

      // Vérifier que c'est le même appareil
      if (storedDeviceId != null && storedDeviceId != _deviceId) {
        print('🔒 Appareil différent détecté, déconnexion de sécurité');
        await _clearAllSecurityData();
        isLogged = false;
        return;
      }

      if (oldToken == null || oldRefreshToken == null) {
        print('❌ Pas de tokens trouvés');
        isLogged = false;
      } else {
        token = oldToken;
        refreshToken = oldRefreshToken;

        bool tokenValid = await _isTokenValid();
        if (!tokenValid) {
          bool refreshSuccess = await _refreshToken();
          if (!refreshSuccess) {
            await signout();
            return;
          }
        }

        isLogged = true;
        notifyListeners();
        _initTimer();

        print('✅ SMSAuthProvider initialisé avec succès - isLogged: $isLogged');
      }

      _startCleanupTimer();
    } catch (e) {
      print('❌ Erreur initAuth: $e');
      await signout();
      rethrow;
    }
  }

  Future<bool> verifyContact(String contact) async {
    try {
      String normalizedContact = _normalizeForBackend(contact);

      print('📱 Contact original: $contact');
      print('📱 Contact normalisé pour backend: $normalizedContact');

      http.Response response = await http.post(
        Uri.http(hostName, '/securecanal/verify-contact'),
        headers: {'Content-type': 'application/json'},
        body: json.encode({'contact': normalizedContact}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        return body['statusCode'] == 200 && body['data']['exists'] == true;
      }
      return false;
    } catch (e) {
      print('Erreur vérification contact: $e');
      return false;
    }
  }

  Future<SMSResult> sendSMSVerification(String phoneNumber) async {
    try {
      if (await _isInCooldown(phoneNumber)) {
        return SMSResult.error(
            'Veuillez attendre avant de demander un nouveau code');
      }

      final phoneForBackend = _normalizeForBackend(phoneNumber);
      final verificationId = _generateVerificationId();

      final result = await _sendSMSViaAPI(phoneForBackend, verificationId);

      if (result.success) {
        final verificationData = SMSVerificationData(
          phoneNumber: phoneNumber,
          verificationId: verificationId,
          createdAt: DateTime.now(),
          expiresAt: DateTime.now().add(Duration(minutes: _codeExpiryMinutes)),
        );

        _activeVerifications[phoneNumber] = verificationData;
        await _saveVerificationData(phoneNumber, verificationData);

        await storage.write(
          key: 'last_sms_sent_$phoneNumber',
          value: DateTime.now().millisecondsSinceEpoch.toString(),
        );

        return SMSResult.success(
          verificationId: verificationId,
          expiresIn: _codeExpiryMinutes * 60,
        );
      } else {
        return result;
      }
    } catch (e) {
      print('Erreur envoi SMS: $e');
      return SMSResult.error('Erreur technique lors de l\'envoi du SMS');
    }
  }

  String _normalizeForBackend(String phoneNumber) {
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    if (cleaned.startsWith('+224')) {
      return cleaned.substring(4);
    } else if (cleaned.startsWith('224')) {
      return cleaned.substring(3);
    }

    if (cleaned.length == 9 &&
        (cleaned.startsWith('6') || cleaned.startsWith('7'))) {
      return cleaned;
    }

    return cleaned;
  }

  Future<SMSResult> verifySMSCode(
      String phoneNumber, String code, String? verificationId) async {
    try {
      SMSVerificationData? verificationData = _activeVerifications[phoneNumber];

      if (verificationData == null) {
        verificationData = await _loadVerificationData(phoneNumber);
      }

      if (verificationData == null) {
        return SMSResult.error('Aucune vérification en cours pour ce numéro');
      }

      if (verificationId != null &&
          verificationData.verificationId != verificationId) {
        return SMSResult.error('ID de vérification invalide');
      }

      if (verificationData.isExpired) {
        await _cleanupVerification(phoneNumber);
        return SMSResult.error('Le code a expiré. Demandez un nouveau code.');
      }

      final phoneForBackend = _normalizeForBackend(phoneNumber);

      print('🔍 Vérification code SMS pour: $phoneForBackend (format backend)');

      http.Response response = await http.post(
        Uri.http(hostName, '/securecanal/verify-sms-code'),
        headers: {'Content-type': 'application/json'},
        body: json.encode({
          'phoneNumber': phoneForBackend,
          'code': code,
          'verificationId': verificationData.verificationId,
        }),
      );

      final Map<String, dynamic> body = json.decode(response.body);

      if (response.statusCode == 200 && body['statusCode'] == 200) {
        await _cleanupVerification(phoneNumber);
        await _markVerificationSuccess(
            phoneForBackend, verificationData.verificationId);
        _verifiedPhone = phoneNumber;
        return SMSResult.success();
      } else {
        return SMSResult.error(body['message'] ?? 'Code incorrect ou expiré');
      }
    } catch (e) {
      print('Erreur vérification code: $e');
      return SMSResult.error('Erreur technique lors de la vérification');
    }
  }

  // 2. Améliorer signinWithSMS avec gestion d'erreurs
  Future<Map<String, dynamic>> signinWithSMS(String phoneNumber) async {
    try {
      print('🔐 === DÉBUT CONNEXION SMS ===');
      print('📱 Numéro: $phoneNumber');

      // 1. Vérifier l'état initial
      print('📊 État initial SMSAuthProvider:');
      print('   - isLogged: $isLogged');
      print('   - AuthProvider référence: ${_authProvider != null}');

      if (_authProvider != null) {
        print('   - AuthProvider.isLogged: ${_authProvider!.isLogged}');
      }

      // 2. Effectuer la connexion
      print('🔄 Appel loginWithSMSVerification...');
      final user = await loginWithSMSVerification(phoneNumber);

      if (user == null) {
        print('❌ loginWithSMSVerification a retourné null');
        return {
          'success': false,
          'message': 'Échec de l\'authentification - Vérifiez vos informations',
          'error': 'LOGIN_FAILED',
        };
      }

      print(
          '✅ Utilisateur connecté: ${user.firstName} ${user.lastName} (ID: ${user.id})');

      // 3. Vérifier que les tokens sont bien présents
      if (token.isEmpty || refreshToken.isEmpty) {
        print('❌ Tokens manquants après connexion');
        return {
          'success': false,
          'message': 'Erreur de configuration des tokens d\'authentification',
          'error': 'TOKEN_ERROR',
        };
      }

      print('✅ Tokens configurés correctement');

      // 4. Créer les informations de session
      final sessionInfo = {
        'sessionExpiry':
            DateTime.now().add(const Duration(days: 10)).toIso8601String(),
        'daysRemaining': 10,
        'hoursRemaining': 240,
        'mobileSessionActive': true,
        'expiryWarning': false,
      };

      // 5. Sauvegarder les données de session
      print('💾 Sauvegarde des données de session...');
      await _saveSessionData(sessionInfo);

      // 6. Synchroniser avec AuthProvider si disponible
      if (_authProvider != null) {
        print('🔄 Synchronisation avec AuthProvider...');
        await syncWithAuthProvider();

        // Vérifier que la synchronisation a fonctionné
        if (_authProvider!.isLogged) {
          print('✅ AuthProvider synchronisé avec succès');
        } else {
          print('⚠️ AuthProvider pas synchronisé, mais SMS connection OK');
        }
      } else {
        print('⚠️ AuthProvider non disponible - connexion SMS seule');
      }

      // 7. Vérifier l'état final
      print('📊 État final:');
      print('   - SMSAuthProvider.isLogged: $isLogged');
      print('   - User: ${user.firstName} ${user.lastName}');
      print('   - Session expire: ${sessionInfo['sessionExpiry']}');

      if (_authProvider != null) {
        print('   - AuthProvider.isLogged: ${_authProvider!.isLogged}');
        print('   - Sync status: ${isSyncedWithAuthProvider}');
      }

      print('✅ === CONNEXION SMS RÉUSSIE ===');

      return {
        'success': true,
        'user': user,
        'sessionInfo': sessionInfo,
        'message': 'Connexion réussie',
        'synchronized': _authProvider?.isLogged ?? false,
      };
    } catch (e, stackTrace) {
      print('❌ === ERREUR CONNEXION SMS ===');
      print('❌ Erreur: $e');
      print('📍 Stack trace: $stackTrace');

      // Nettoyer l'état en cas d'erreur
      await _cleanupOnError();

      return {
        'success': false,
        'message': 'Erreur technique lors de la connexion',
        'error': e.toString(),
        'details': 'Consultez les logs pour plus de détails',
      };
    }
  }

  Future<void> _cleanupOnError() async {
    try {
      print('🗑️ Nettoyage après erreur...');

      // Réinitialiser les variables d'état
      token = '';
      refreshToken = '';
      isLogged = false;
      _verifiedPhone = null;

      // Nettoyer les vérifications actives
      _activeVerifications.clear();

      // Ne pas nettoyer complètement le storage pour préserver les paramètres utilisateur
      // Nettoyer seulement les données de session en cours
      await storage.delete(key: 'token');
      await storage.delete(key: 'refreshToken');

      print('✅ Nettoyage terminé');
    } catch (e) {
      print('❌ Erreur lors du nettoyage: $e');
    }
  }

  // 1. Améliorer loginWithSMSVerification avec debug détaillé
  Future<User?> loginWithSMSVerification(String phoneNumber) async {
    try {
      final phoneForBackend = _normalizeForBackend(phoneNumber);

      print('🔐 Login SMS avec: $phoneForBackend (format backend)');

      http.Response response = await http.post(
        Uri.http(hostName, '/securecanal/sms-login'),
        headers: {'Content-type': 'application/json'},
        body: json.encode({
          'phoneNumber': phoneForBackend,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'platform': Platform.isAndroid ? 'android' : 'ios',
        }),
      );

      print('📡 Response Status Code: ${response.statusCode}');
      print('📡 Response Body: ${response.body}');

      final Map<String, dynamic> body = json.decode(response.body);

      print('📊 Body statusCode: ${body['statusCode']}');
      print('📊 Body status: ${body['status']}');
      print('📊 Body message: ${body['message']}');

      // Condition plus flexible pour gérer différents formats de réponse
      bool isSuccess = false;

      if (response.statusCode == 200) {
        // Vérifier plusieurs variantes possibles
        if (body['statusCode'] == 200 ||
            body['status'] == 'OK' ||
            body['success'] == true ||
            (body['data'] != null && body['data']['user'] != null)) {
          isSuccess = true;
        }
      }

      if (isSuccess && body['data'] != null) {
        final Map<String, dynamic> data = body['data'];

        if (data['user'] == null) {
          print('❌ Données utilisateur manquantes dans data');
          return null;
        }

        print('👤 Données utilisateur trouvées: ${data['user']}');

        final User user = User.fromJson(data['user']);

        // Vérifier que les tokens sont présents
        final accessToken = data['access_token'];
        final refreshTokenValue = data['refresh_token'];

        if (accessToken == null || refreshTokenValue == null) {
          print(
              '❌ Tokens manquants - access_token: $accessToken, refresh_token: $refreshTokenValue');
          return null;
        }

        token = accessToken;
        refreshToken = refreshTokenValue;

        // Sauvegarder toutes les données
        await storage.write(key: 'token', value: token);
        await storage.write(key: 'refreshToken', value: refreshToken);
        await storage.write(key: 'idUser', value: '${user.id}');
        await storage.write(key: 'firstName', value: user.firstName ?? '');
        await storage.write(key: 'lastName', value: user.lastName ?? '');
        await storage.write(key: 'phone', value: phoneNumber);
        await storage.write(key: 'current_phone', value: phoneNumber);
        await storage.write(key: LAST_LOGIN_METHOD_KEY, value: 'sms');
        await _saveDeviceId();

        await _cleanupVerification(phoneNumber);

        isLogged = true;
        _initTimer();
        notifyListeners();

        print(
            '✅ Connexion SMS réussie pour: ${user.firstName} ${user.lastName}');
        return user;
      } else {
        print('❌ Échec connexion SMS - StatusCode: ${response.statusCode}');
        print('❌ Body: ${body}');
        return null;
      }
    } catch (e, stackTrace) {
      print('❌ Erreur connexion SMS: $e');
      print('📍 Stack trace: $stackTrace');
      return null;
    }
  }

  Future<void> _saveSessionData(Map<String, dynamic> sessionData) async {
    try {
      print('💾 Sauvegarde des données de session mobile...');

      final sessionExpiry = sessionData['sessionExpiry'].toString();

      // Sauvegarder avec TOUTES les variantes de clés pour compatibilité
      await storage.write(key: MOBILE_SESSION_ACTIVE_KEY, value: 'true');
      await storage.write(key: MOBILE_SESSION_EXPIRY_KEY, value: sessionExpiry);
      await storage.write(key: SESSION_ACTIVE_KEY, value: 'true');
      await storage.write(key: SESSION_EXPIRY_KEY, value: sessionExpiry);
      await storage.write(key: 'mobileSessionActive', value: 'true');
      await storage.write(key: 'sessionExpiry', value: sessionExpiry);

      print('✅ Session mobile sauvegardée avec toutes les variantes de clés');

      // Debug
      final allData = await storage.readAll();
      print('📦 Clés de session sauvegardées:');
      allData.forEach((key, value) {
        if (key.toLowerCase().contains('session')) {
          print('  - $key: $value');
        }
      });
    } catch (e) {
      print('❌ Erreur sauvegarde session: $e');
    }
  }

  Future<bool> hasMobileSession() async {
    try {
      // Utiliser les mêmes clés que AuthProvider
      final sessionActive =
          await storage.read(key: MOBILE_SESSION_ACTIVE_KEY) ??
              await storage.read(key: SESSION_ACTIVE_KEY) ??
              await storage.read(key: 'mobileSessionActive');

      final sessionExpiry =
          await storage.read(key: MOBILE_SESSION_EXPIRY_KEY) ??
              await storage.read(key: SESSION_EXPIRY_KEY) ??
              await storage.read(key: 'sessionExpiry');

      if (sessionActive != 'true' || sessionExpiry == null) {
        return false;
      }

      final expiry = DateTime.parse(sessionExpiry);
      return expiry.isAfter(DateTime.now());
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getMobileSessionInfo() async {
    try {
      final sessionExpiry =
          await storage.read(key: MOBILE_SESSION_EXPIRY_KEY) ??
              await storage.read(key: SESSION_EXPIRY_KEY) ??
              await storage.read(key: 'sessionExpiry');

      if (sessionExpiry != null) {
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
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Méthodes privées
  Future<void> _initializeDeviceId() async {
    try {
      final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      String identifier = '';

      if (Platform.isAndroid) {
        final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        identifier = '${androidInfo.model}_${androidInfo.id}';
      } else if (Platform.isIOS) {
        final IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        identifier = '${iosInfo.model}_${iosInfo.identifierForVendor}';
      }

      final bytes = utf8.encode(identifier);
      final digest = sha256.convert(bytes);
      _deviceId = digest.toString().substring(0, 16);
    } catch (e) {
      _deviceId = DateTime.now().millisecondsSinceEpoch.toString();
    }
  }

  Future<void> _saveDeviceId() async {
    if (_deviceId != null) {
      await storage.write(key: 'device_id', value: _deviceId!);
    }
  }

  String _generateVerificationId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecond;
    return '$timestamp$random'.substring(0, 16);
  }

  Future<bool> _isInCooldown(String phoneNumber) async {
    try {
      final lastSentStr = await storage.read(key: 'last_sms_sent_$phoneNumber');
      if (lastSentStr == null) return false;

      final lastSent =
          DateTime.fromMillisecondsSinceEpoch(int.parse(lastSentStr));
      final cooldownEnd =
          lastSent.add(Duration(seconds: _resendCooldownSeconds));

      return DateTime.now().isBefore(cooldownEnd);
    } catch (e) {
      return false;
    }
  }

  Future<SMSResult> _sendSMSViaAPI(
      String phoneNumber, String verificationId) async {
    try {
      print('📤 Envoi SMS pour: $phoneNumber (format backend)');

      http.Response response = await http.post(
        Uri.http(hostName, '/securecanal/send-sms'),
        headers: {'Content-type': 'application/json'},
        body: json.encode({
          'phoneNumber': phoneNumber,
          'verificationId': verificationId,
        }),
      );

      final Map<String, dynamic> body = json.decode(response.body);

      if (response.statusCode == 200 && body['statusCode'] == 200) {
        return SMSResult.success();
      } else {
        return SMSResult.error(
            body['message'] ?? 'Erreur lors de l\'envoi du SMS');
      }
    } catch (e) {
      return SMSResult.error('Erreur de connexion');
    }
  }

  Future<void> _markVerificationSuccess(
      String phoneNumber, String verificationId) async {
    try {
      await http.post(
        Uri.http(hostName, '/securecanal/mark-sms-verified'),
        headers: {'Content-type': 'application/json'},
        body: json.encode({
          'phoneNumber': phoneNumber,
          'verificationId': verificationId,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } catch (e) {
      print('Erreur marquage vérification: $e');
    }
  }

  Future<void> _saveVerificationData(
      String phoneNumber, SMSVerificationData data) async {
    await storage.write(
      key: 'verification_$phoneNumber',
      value: json.encode(data.toJson()),
    );
  }

  Future<SMSVerificationData?> _loadVerificationData(String phoneNumber) async {
    try {
      final dataStr = await storage.read(key: 'verification_$phoneNumber');
      if (dataStr == null) return null;

      final dataJson = json.decode(dataStr);
      return SMSVerificationData.fromJson(dataJson);
    } catch (e) {
      return null;
    }
  }

  Future<void> _cleanupVerification(String phoneNumber) async {
    _activeVerifications.remove(phoneNumber);
    await storage.delete(key: 'verification_$phoneNumber');
    await storage.delete(key: 'last_sms_sent_$phoneNumber');
  }

  Future<void> _clearAllSecurityData() async {
    try {
      await storage.deleteAll();
      token = '';
      refreshToken = '';
      isLogged = false;
      _cancelTimer();
    } catch (e) {
      print('Erreur nettoyage sécurité: $e');
    }
  }

  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _cleanupExpiredVerifications();
    });
  }

  void _cleanupExpiredVerifications() {
    final now = DateTime.now();
    final expiredPhones = <String>[];

    for (final entry in _activeVerifications.entries) {
      if (entry.value.isExpired) {
        expiredPhones.add(entry.key);
      }
    }

    for (final phone in expiredPhones) {
      _cleanupVerification(phone);
    }
  }

  Future<int> getRemainingCooldown(String phoneNumber) async {
    try {
      final lastSentStr = await storage.read(key: 'last_sms_sent_$phoneNumber');
      if (lastSentStr == null) return 0;

      final lastSent =
          DateTime.fromMillisecondsSinceEpoch(int.parse(lastSentStr));
      final cooldownEnd =
          lastSent.add(Duration(seconds: _resendCooldownSeconds));
      final remaining = cooldownEnd.difference(DateTime.now()).inSeconds;

      return remaining > 0 ? remaining : 0;
    } catch (e) {
      return 0;
    }
  }

  Future<bool> canResendSMS(String phoneNumber) async {
    return !(await _isInCooldown(phoneNumber));
  }

  Future<String> getCooldownMessage(String phoneNumber) async {
    final remaining = await getRemainingCooldown(phoneNumber);
    if (remaining > 0) {
      return 'Vous pourrez renvoyer le code dans ${remaining}s';
    }
    return 'Vous pouvez maintenant renvoyer le code';
  }

  // Méthodes de formatage et validation
  String formatPhoneForDisplay(String phoneNumber) {
    String normalized = normalizePhoneNumber(phoneNumber);

    if (normalized.startsWith('+224') && normalized.length == 13) {
      String nationalNumber = normalized.substring(4);

      if (nationalNumber.length == 9) {
        return '${nationalNumber.substring(0, 3)}-${nationalNumber.substring(3, 6)}-${nationalNumber.substring(6, 9)}';
      }
    }

    return phoneNumber;
  }

  String formatPhoneForInput(String input) {
    String cleaned = input.replaceAll(RegExp(r'[^\d]'), '');

    if (cleaned.length > 9) {
      cleaned = cleaned.substring(0, 9);
    }

    if (cleaned.length <= 3) {
      return cleaned;
    } else if (cleaned.length <= 6) {
      return '${cleaned.substring(0, 3)}-${cleaned.substring(3)}';
    } else {
      return '${cleaned.substring(0, 3)}-${cleaned.substring(3, 6)}-${cleaned.substring(6)}';
    }
  }

  bool isValidPartialPhone(String input) {
    String cleaned = input.replaceAll(RegExp(r'[^\d]'), '');

    if (cleaned.isEmpty) return true;
    if (cleaned.length == 1) return cleaned == '6' || cleaned == '7';

    return (cleaned.startsWith('6') || cleaned.startsWith('7')) &&
        cleaned.length <= 9;
  }

  String getPhonePlaceholder(String currentInput) {
    String cleaned = currentInput.replaceAll(RegExp(r'[^\d]'), '');

    if (cleaned.isEmpty) {
      return '621-000-888';
    } else if (cleaned.length <= 3) {
      return '${cleaned.padRight(3, '●')}-●●●-●●●';
    } else if (cleaned.length <= 6) {
      String part1 = cleaned.substring(0, 3);
      String part2 = cleaned.substring(3).padRight(3, '●');
      return '$part1-$part2-●●●';
    } else {
      String part1 = cleaned.substring(0, 3);
      String part2 = cleaned.substring(3, 6);
      String part3 = cleaned.substring(6).padRight(3, '●');
      return '$part1-$part2-$part3';
    }
  }

  String getPhoneValidationError(String input) {
    if (input.isEmpty) {
      return 'Veuillez saisir votre numéro de téléphone';
    }

    String cleaned = input.replaceAll(RegExp(r'[^\d]'), '');

    if (cleaned.length < 9) {
      return 'Le numéro doit contenir 9 chiffres';
    }

    if (cleaned.length > 9) {
      return 'Le numéro ne peut pas contenir plus de 9 chiffres';
    }

    if (!cleaned.startsWith('6') && !cleaned.startsWith('7')) {
      return 'Le numéro doit commencer par 6 ou 7';
    }

    return '';
  }

  Map<String, String> getPhoneNumberInfo(String input) {
    return {
      'input': input,
      'cleaned': input.replaceAll(RegExp(r'[^\d+]'), ''),
      'normalized': normalizePhoneNumber(input),
      'display': formatPhoneForDisplay(input),
      'formatted': formatPhoneForInput(input),
      'isValid': isValidPhoneNumber(input).toString(),
      'error': getPhoneValidationError(input),
    };
  }

  bool isValidPhoneNumber(String phoneNumber) {
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    final internationalPattern = RegExp(r'^\+224[67]\d{8}$');
    if (internationalPattern.hasMatch(cleaned)) {
      return true;
    }

    final nationalPattern = RegExp(r'^[67]\d{8}$');
    if (nationalPattern.hasMatch(cleaned)) {
      return true;
    }

    return false;
  }

  String normalizePhoneNumber(String input) {
    String cleaned = input.replaceAll(RegExp(r'[^\d+]'), '');

    if (cleaned.startsWith('+224') && cleaned.length == 13) {
      return cleaned;
    }

    if (cleaned.startsWith('224') && cleaned.length == 12) {
      return '+$cleaned';
    }

    if ((cleaned.startsWith('6') || cleaned.startsWith('7')) &&
        cleaned.length == 9) {
      return '+224$cleaned';
    }

    if (cleaned.length >= 9) {
      String lastNineDigits = cleaned.substring(cleaned.length - 9);
      if (lastNineDigits.startsWith('6') || lastNineDigits.startsWith('7')) {
        return '+224$lastNineDigits';
      }
    }

    return cleaned;
  }

  String getErrorMessage(String? error) {
    if (error == null) return 'Erreur inconnue';

    final errorMessages = {
      'Trop de tentatives récentes':
          'Vous avez fait trop de tentatives. Patientez avant de réessayer.',
      'Code incorrect ou expiré': 'Le code saisi est incorrect ou a expiré.',
      'Aucune vérification en cours pour ce numéro':
          'Aucune vérification SMS en cours.',
      'Le code a expiré. Demandez un nouveau code.':
          'Votre code SMS a expiré. Demandez-en un nouveau.',
    };

    return errorMessages[error] ?? error;
  }

  // Méthodes de gestion des tokens
  Future<bool> _isTokenValid() async {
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
    try {
      http.Response response = await http.get(
        Uri.http(hostName, '/auth/refresh-token'),
        headers: {'authorization': 'Bearer $refreshToken'},
      );

      final Map<String, dynamic> body = json.decode(response.body);

      if (response.statusCode == 200) {
        final User user = User.fromJson(body['data']['user']);

        token = body['data']['access_token'];
        refreshToken = body['data']['refresh_token'];

        await storage.write(key: 'token', value: token);
        await storage.write(key: 'refreshToken', value: refreshToken);
        await storage.write(key: 'firstName', value: user.firstName);

        notifyListeners();
        return true;
      } else {
        return false;
      }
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
      isLogged = false;
      token = '';
      refreshToken = '';

      _activeVerifications.clear();

      await storage.deleteAll();
      _timer?.cancel();
      _cleanupTimer?.cancel();
      notifyListeners();
    } catch (e) {
      print('Logout error: $e');
      rethrow;
    }
  }

  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<bool> testBackendConnection() async {
    try {
      final response = await http.get(
        Uri.http(hostName, '/actuator/health'),
        headers: {'Content-type': 'application/json'},
      ).timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print('Backend connection test failed: $e');
      return false;
    }
  }
}
