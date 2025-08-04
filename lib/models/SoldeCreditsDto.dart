class SoldeCreditsDto {
  final int? id;
  final double amount;
  final double? lastAmount;
  final int? userId;
  final DateTime? createdAt;

  SoldeCreditsDto({
    this.id,
    required this.amount,
    this.lastAmount,
    this.userId,
    this.createdAt,
  });

  factory SoldeCreditsDto.fromJson(Map<String, dynamic> json) {
    return SoldeCreditsDto(
      id: json['id'],
      amount: (json['amount'] ?? 0).toDouble(),
      lastAmount: json['lastAmount']?.toDouble(),
      userId: json['userId'],
      createdAt:
          json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'lastAmount': lastAmount,
      'userId': userId,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
