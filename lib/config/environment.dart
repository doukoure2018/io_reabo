class Environment {
  static const bool isProd = bool.fromEnvironment('dart.vm.product');

  // Base URL components
  static const String prodDomain = '79.137.36.125:8089';
  static const String devDomain = '10.0.2.2:8080';
  // Full URLs using string interpolation
  static const String prodApiUrl = prodDomain;
  static const String devApiUrl = devDomain;

  static String get apiBaseUrl {
    return isProd ? prodApiUrl : devApiUrl;
  }

  static Map<String, dynamic> get config {
    return {
      'production': isProd,
      'apiBaseUrl': apiBaseUrl,
    };
  }
}
