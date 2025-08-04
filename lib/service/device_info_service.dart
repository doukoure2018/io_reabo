import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

class DeviceInfoService {
  static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  static Future<Map<String, String>> getDeviceInfo() async {
    try {
      String? deviceId;
      String? deviceModel;
      String platform = Platform.operatingSystem.toUpperCase();

      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        deviceId = androidInfo.id;
        deviceModel = '${androidInfo.brand} ${androidInfo.model}';
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? 'unknown';
        deviceModel = iosInfo.model;
      }

      // Récupérer la version de l'app
      final packageInfo = await PackageInfo.fromPlatform();
      String appVersion = packageInfo.version;

      return {
        'deviceId': deviceId ?? 'unknown',
        'deviceModel': deviceModel ?? 'unknown',
        'platform': platform,
        'appVersion': appVersion,
      };
    } catch (e) {
      print('Erreur récupération device info: $e');
      return {
        'deviceId': 'unknown',
        'deviceModel': 'unknown',
        'platform': Platform.operatingSystem.toUpperCase(),
        'appVersion': '1.0.0',
      };
    }
  }
}
