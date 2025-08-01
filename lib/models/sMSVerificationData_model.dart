class SMSVerificationData {
  final String phoneNumber;
  final String verificationId;
  final DateTime createdAt;
  final DateTime expiresAt;

  SMSVerificationData({
    required this.phoneNumber,
    required this.verificationId,
    required this.createdAt,
    required this.expiresAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'verificationId': verificationId,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
    };
  }

  factory SMSVerificationData.fromJson(Map<String, dynamic> json) {
    return SMSVerificationData(
      phoneNumber: json['phoneNumber'],
      verificationId: json['verificationId'],
      createdAt: DateTime.parse(json['createdAt']),
      expiresAt: DateTime.parse(json['expiresAt']),
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
