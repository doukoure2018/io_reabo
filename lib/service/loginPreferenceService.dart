import 'package:shared_preferences/shared_preferences.dart';

class LoginPreferenceService {
  static const String _prefersSMSKey = 'prefers_sms_login';
  static const String _hasSeenPromoKey = 'has_seen_sms_promo';

  static Future<bool> getPrefersSMS() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefersSMSKey) ?? false;
  }

  static Future<void> setPrefersSMS(bool prefers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefersSMSKey, prefers);
  }

  static Future<bool> getHasSeenPromo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasSeenPromoKey) ?? false;
  }

  static Future<void> setHasSeenPromo(bool hasSeen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasSeenPromoKey, hasSeen);
  }

  // Méthode pour réinitialiser les préférences (debug)
  static Future<void> resetPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefersSMSKey);
    await prefs.remove(_hasSeenPromoKey);
  }
}
