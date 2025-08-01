class TransactionDto {
  final int? id;
  final int? userId;
  final String? decoderNumber;
  final String? packageId;
  final String? languageOptionId;
  final String? durationId;
  final int? amountGnf;
  final DateTime? transactionDate;
  final String? status;
  final String? paymentMethod;
  final String? referenceNumber;

  TransactionDto({
    this.id,
    this.userId,
    this.decoderNumber,
    this.packageId,
    this.languageOptionId,
    this.durationId,
    this.amountGnf,
    this.transactionDate,
    this.status,
    this.paymentMethod,
    this.referenceNumber,
  });

  // Factory constructor for creating instance from JSON
  factory TransactionDto.fromJson(Map<String, dynamic> json) {
    return TransactionDto(
      id: json['id'],
      userId: json['userId'],
      decoderNumber: json['decoderNumber'],
      packageId: json['packageId'],
      languageOptionId: json['languageOptionId'],
      durationId: json['durationId'],
      amountGnf: json['amountGnf'],
      transactionDate: json['transactionDate'] != null
          ? DateTime.parse(json['transactionDate'])
          : null,
      status: json['status'],
      paymentMethod: json['paymentMethod'],
      referenceNumber: json['referenceNumber'],
    );
  }

  // Method for converting instance to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'decoderNumber': decoderNumber,
      'packageId': packageId,
      'languageOptionId': languageOptionId,
      'durationId': durationId,
      'amountGnf': amountGnf,
      'transactionDate': transactionDate?.toIso8601String(),
      'status': status,
      'paymentMethod': paymentMethod,
      'referenceNumber': referenceNumber,
    };
  }

  // CopyWith method for creating modified copies
  TransactionDto copyWith({
    int? id,
    int? userId,
    String? decoderNumber,
    String? packageId,
    String? languageOptionId,
    String? durationId,
    int? amountGnf,
    DateTime? transactionDate,
    String? status,
    String? paymentMethod,
    String? referenceNumber,
  }) {
    return TransactionDto(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      decoderNumber: decoderNumber ?? this.decoderNumber,
      packageId: packageId ?? this.packageId,
      languageOptionId: languageOptionId ?? this.languageOptionId,
      durationId: durationId ?? this.durationId,
      amountGnf: amountGnf ?? this.amountGnf,
      transactionDate: transactionDate ?? this.transactionDate,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      referenceNumber: referenceNumber ?? this.referenceNumber,
    );
  }

  // toString method for debugging
  @override
  String toString() {
    return 'TransactionDto(id: $id, userId: $userId, decoderNumber: $decoderNumber, packageId: $packageId, languageOptionId: $languageOptionId, durationId: $durationId, amountGnf: $amountGnf, transactionDate: $transactionDate, status: $status, paymentMethod: $paymentMethod, referenceNumber: $referenceNumber)';
  }

  // Equality operator
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TransactionDto &&
        other.id == id &&
        other.userId == userId &&
        other.decoderNumber == decoderNumber &&
        other.packageId == packageId &&
        other.languageOptionId == languageOptionId &&
        other.durationId == durationId &&
        other.amountGnf == amountGnf &&
        other.transactionDate == transactionDate &&
        other.status == status &&
        other.paymentMethod == paymentMethod &&
        other.referenceNumber == referenceNumber;
  }

  // HashCode
  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        decoderNumber.hashCode ^
        packageId.hashCode ^
        languageOptionId.hashCode ^
        durationId.hashCode ^
        amountGnf.hashCode ^
        transactionDate.hashCode ^
        status.hashCode ^
        paymentMethod.hashCode ^
        referenceNumber.hashCode;
  }
}
