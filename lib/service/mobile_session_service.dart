import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

class MobileSessionService {
  static const String _sessionExpiryKey = 'mobile_session_expiry';
  static const String _sessionActiveKey = 'mobile_session_active';
  static const String _lastLoginMethodKey = 'last_login_method';
  static const String _sessionCreatedAtKey = 'mobile_session_created_at';
  static const String _sessionPhoneKey = 'mobile_session_phone';

  static const int sessionDurationDays = 10;
  static const int warningThresholdDays = 2;

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Créer une nouvelle session mobile
  Future<void> createMobileSession({
    required String phoneNumber,
    DateTime? customExpiry,
  }) async {
    final now = DateTime.now();
    final expiry =
        customExpiry ?? now.add(const Duration(days: sessionDurationDays));

    await _storage.write(key: _sessionActiveKey, value: 'true');
    await _storage.write(
        key: _sessionExpiryKey, value: expiry.toIso8601String());
    await _storage.write(
        key: _sessionCreatedAtKey, value: now.toIso8601String());
    await _storage.write(key: _sessionPhoneKey, value: phoneNumber);
    await _storage.write(key: _lastLoginMethodKey, value: 'mobile_session');
  }

  // Vérifier si une session est active
  Future<bool> isSessionActive() async {
    try {
      final activeStr = await _storage.read(key: _sessionActiveKey);
      final expiryStr = await _storage.read(key: _sessionExpiryKey);

      if (activeStr != 'true' || expiryStr == null) {
        return false;
      }

      final expiry = DateTime.parse(expiryStr);
      return expiry.isAfter(DateTime.now());
    } catch (e) {
      return false;
    }
  }

  // Obtenir les informations de session
  Future<MobileSessionInfo?> getSessionInfo() async {
    try {
      final activeStr = await _storage.read(key: _sessionActiveKey);
      final expiryStr = await _storage.read(key: _sessionExpiryKey);
      final createdAtStr = await _storage.read(key: _sessionCreatedAtKey);
      final phone = await _storage.read(key: _sessionPhoneKey);

      if (activeStr != 'true' || expiryStr == null) {
        return null;
      }

      final expiry = DateTime.parse(expiryStr);
      final createdAt =
          createdAtStr != null ? DateTime.parse(createdAtStr) : null;

      return MobileSessionInfo(
        isActive: expiry.isAfter(DateTime.now()),
        expiry: expiry,
        createdAt: createdAt,
        phoneNumber: phone,
      );
    } catch (e) {
      return null;
    }
  }

  // Révoquer la session
  Future<void> revokeSession() async {
    await _storage.delete(key: _sessionActiveKey);
    await _storage.delete(key: _sessionExpiryKey);
    await _storage.delete(key: _sessionCreatedAtKey);
    await _storage.delete(key: _sessionPhoneKey);
  }

  // Étendre la session (si nécessaire dans le futur)
  Future<void> extendSession({int additionalDays = sessionDurationDays}) async {
    final currentInfo = await getSessionInfo();
    if (currentInfo != null && currentInfo.isActive) {
      final newExpiry = DateTime.now().add(Duration(days: additionalDays));
      await _storage.write(
          key: _sessionExpiryKey, value: newExpiry.toIso8601String());
    }
  }

  // Vérifier si la session expire bientôt
  Future<bool> isExpiringSoon() async {
    final info = await getSessionInfo();
    if (info == null || !info.isActive) return false;

    final daysRemaining = info.expiry.difference(DateTime.now()).inDays;
    return daysRemaining <= warningThresholdDays;
  }

  // Obtenir le temps restant formaté
  Future<String> getFormattedTimeRemaining() async {
    final info = await getSessionInfo();
    if (info == null || !info.isActive) return 'Session expirée';

    final duration = info.expiry.difference(DateTime.now());

    if (duration.inDays > 0) {
      return '${duration.inDays} jour${duration.inDays > 1 ? 's' : ''}';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} heure${duration.inHours > 1 ? 's' : ''}';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes} minute${duration.inMinutes > 1 ? 's' : ''}';
    } else {
      return 'Quelques instants';
    }
  }

  // Nettoyer toutes les données de session
  Future<void> clearAllSessionData() async {
    await revokeSession();
    await _storage.delete(key: _lastLoginMethodKey);
  }
}

// Classe modèle pour les informations de session
class MobileSessionInfo {
  final bool isActive;
  final DateTime expiry;
  final DateTime? createdAt;
  final String? phoneNumber;

  MobileSessionInfo({
    required this.isActive,
    required this.expiry,
    this.createdAt,
    this.phoneNumber,
  });

  int get daysRemaining =>
      isActive ? expiry.difference(DateTime.now()).inDays : 0;
  int get hoursRemaining =>
      isActive ? expiry.difference(DateTime.now()).inHours : 0;
  bool get isExpiringSoon =>
      daysRemaining <= MobileSessionService.warningThresholdDays;

  String get expiryFormatted =>
      DateFormat('EEEE d MMMM yyyy à HH:mm', 'fr_FR').format(expiry);

  Map<String, dynamic> toJson() => {
        'isActive': isActive,
        'expiry': expiry.toIso8601String(),
        'createdAt': createdAt?.toIso8601String(),
        'phoneNumber': phoneNumber,
        'daysRemaining': daysRemaining,
        'hoursRemaining': hoursRemaining,
        'isExpiringSoon': isExpiringSoon,
        'expiryFormatted': expiryFormatted,
      };
}
