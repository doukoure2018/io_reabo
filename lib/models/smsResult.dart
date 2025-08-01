class SMSResult {
  final bool success;
  final String? message;
  final String? verificationId;
  final int? expiresIn;

  SMSResult({
    required this.success,
    this.message,
    this.verificationId,
    this.expiresIn,
  });

  factory SMSResult.success({String? verificationId, int? expiresIn}) {
    return SMSResult(
      success: true,
      verificationId: verificationId,
      expiresIn: expiresIn,
    );
  }

  factory SMSResult.error(String message) {
    return SMSResult(
      success: false,
      message: message,
    );
  }
}
