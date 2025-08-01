class SMSSigninForm {
  final String phoneNumber;

  SMSSigninForm({required this.phoneNumber});

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
    };
  }

  factory SMSSigninForm.fromJson(Map<String, dynamic> json) {
    return SMSSigninForm(
      phoneNumber: json['phoneNumber'] ?? '',
    );
  }
}

class SMSVerificationForm {
  final String phoneNumber;
  final String code;
  final String verificationId;

  SMSVerificationForm({
    required this.phoneNumber,
    required this.code,
    required this.verificationId,
  });

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'code': code,
      'verificationId': verificationId,
    };
  }

  factory SMSVerificationForm.fromJson(Map<String, dynamic> json) {
    return SMSVerificationForm(
      phoneNumber: json['phoneNumber'] ?? '',
      code: json['code'] ?? '',
      verificationId: json['verificationId'] ?? '',
    );
  }
}
