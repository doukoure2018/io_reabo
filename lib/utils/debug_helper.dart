import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';

class QuickDebug {
  // Méthode 1 : Diagnostic complet
  static Future<void> diagnose(BuildContext context) async {
    print('\n🔍 === DIAGNOSTIC SESSION MOBILE ===');
    print('Heure: ${DateTime.now()}');

    final storage = FlutterSecureStorage();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final smsProvider = Provider.of<SMSAuthProvider>(context, listen: false);

    // 1. État des providers
    print('\n📦 PROVIDERS:');
    print('├─ AuthProvider.isLogged: ${authProvider.isLogged ? "✅" : "❌"}');
    print('└─ SMSProvider.isLogged: ${smsProvider.isLogged ? "✅" : "❌"}');

    // 2. Contenu du storage
    print('\n💾 STORAGE:');
    final keys = [
      'mobile_session_active',
      'mobile_session_expiry',
      'session_active',
      'session_expiry',
      'mobileSessionActive',
      'sessionExpiry',
    ];

    String? foundExpiry;
    for (final key in keys) {
      final value = await storage.read(key: key);
      if (value != null) {
        print(
            '├─ $key: ${value.length > 50 ? value.substring(0, 50) + "..." : value}');
        if (key.contains('expiry') || key.contains('Expiry')) {
          foundExpiry = value;
        }
      } else {
        print('├─ $key: ❌ NULL');
      }
    }

    // 3. Validation de la date
    if (foundExpiry != null) {
      print('\n📅 VALIDATION DATE:');
      try {
        final date = DateTime.parse(foundExpiry);
        final now = DateTime.now();
        final diff = date.difference(now);
        print('├─ Date: $date');
        print('├─ Maintenant: $now');
        print(
            '├─ Différence: ${diff.inDays} jours, ${diff.inHours % 24} heures');
        print('└─ Valide: ${date.isAfter(now) ? "✅" : "❌"}');
      } catch (e) {
        print('└─ ❌ Erreur parsing: $e');
      }
    }

    // 4. Tests des méthodes
    print('\n🧪 TESTS MÉTHODES:');
    final authHas = await authProvider.hasMobileSession();
    print('├─ AuthProvider.hasMobileSession(): ${authHas ? "✅" : "❌"}');

    final smsHas = await smsProvider.hasMobileSession();
    print('├─ SMSProvider.hasMobileSession(): ${smsHas ? "✅" : "❌"}');

    final authInfo = await authProvider.getMobileSessionInfo();
    print(
        '├─ AuthProvider.getMobileSessionInfo(): ${authInfo != null ? "✅ Data" : "❌ NULL"}');

    final smsInfo = await smsProvider.getMobileSessionInfo();
    print(
        '└─ SMSProvider.getMobileSessionInfo(): ${smsInfo != null ? "✅ Data" : "❌ NULL"}');

    print('\n=== FIN DIAGNOSTIC ===\n');
  }

  // Méthode 2 : Correction automatique
  static Future<bool> autoFix(BuildContext context) async {
    print('\n🔧 === CORRECTION AUTOMATIQUE ===');

    try {
      final storage = FlutterSecureStorage();

      // 1. Chercher une date d'expiration valide
      String? validExpiry;
      final expiryKeys = [
        'session_expiry',
        'sessionExpiry',
        'mobile_session_expiry'
      ];

      for (final key in expiryKeys) {
        final value = await storage.read(key: key);
        if (value != null) {
          try {
            final date = DateTime.parse(value);
            if (date.isAfter(DateTime.now())) {
              validExpiry = value;
              print('✅ Date valide trouvée dans: $key');
              break;
            }
          } catch (e) {
            continue;
          }
        }
      }

      if (validExpiry == null) {
        print('❌ Aucune session valide trouvée');
        return false;
      }

      // 2. Corriger toutes les clés
      print('📝 Écriture des clés corrigées...');
      await storage.write(key: 'mobile_session_active', value: 'true');
      await storage.write(key: 'mobile_session_expiry', value: validExpiry);
      await storage.write(key: 'session_active', value: 'true');
      await storage.write(key: 'session_expiry', value: validExpiry);
      await storage.write(key: 'mobileSessionActive', value: 'true');
      await storage.write(key: 'sessionExpiry', value: validExpiry);

      // 3. Réinitialiser les providers
      print('🔄 Réinitialisation des providers...');
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final smsProvider = Provider.of<SMSAuthProvider>(context, listen: false);

      await authProvider.initAuth();
      await smsProvider.initAuth();

      // 4. Vérifier le résultat
      final authHas = await authProvider.hasMobileSession();
      final smsHas = await smsProvider.hasMobileSession();

      if (authHas || smsHas) {
        print('✅ Session corrigée avec succès!');
        return true;
      } else {
        print('❌ Correction échouée');
        return false;
      }
    } catch (e) {
      print('❌ Erreur: $e');
      return false;
    } finally {
      print('=== FIN CORRECTION ===\n');
    }
  }

  // Méthode 3 : Créer une session de test
  static Future<void> createTestSession(BuildContext context,
      {int days = 7}) async {
    print('\n🧪 === CRÉATION SESSION TEST ===');

    try {
      final storage = FlutterSecureStorage();
      final expiry = DateTime.now().add(Duration(days: days)).toIso8601String();

      print('📝 Création session de $days jours...');
      await storage.write(key: 'mobile_session_active', value: 'true');
      await storage.write(key: 'mobile_session_expiry', value: expiry);
      await storage.write(key: 'session_active', value: 'true');
      await storage.write(key: 'session_expiry', value: expiry);

      print('✅ Session test créée');
      print('📅 Expire le: $expiry');

      // Réinitialiser les providers
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.initAuth();

      print('=== FIN CRÉATION ===\n');
    } catch (e) {
      print('❌ Erreur: $e');
    }
  }
}
