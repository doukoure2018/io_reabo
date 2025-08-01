class SessionExpiredException implements Exception {
  final String message;

  SessionExpiredException([this.message = 'Session expirée']);

  @override
  String toString() => message;
}
