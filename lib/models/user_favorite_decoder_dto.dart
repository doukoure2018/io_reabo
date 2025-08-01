class UserFavoriteDecoderDto {
  final int userId;
  final String decoderNumber;
  final DateTime? createdAt;

  const UserFavoriteDecoderDto({
    required this.userId,
    required this.decoderNumber,
    this.createdAt,
  });

  // Factory constructor pour créer depuis JSON
  factory UserFavoriteDecoderDto.fromJson(Map<String, dynamic> json) {
    return UserFavoriteDecoderDto(
      userId: json['userId'] as int? ?? json['user_id'] as int,
      decoderNumber:
          json['decoderNumber'] as String? ?? json['decoder_number'] as String,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : json['created_at'] != null
              ? DateTime.parse(json['created_at'] as String)
              : null,
    );
  }

  // Méthode pour convertir en JSON
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'decoderNumber': decoderNumber,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  // Méthode copyWith pour l'immutabilité
  UserFavoriteDecoderDto copyWith({
    int? userId,
    String? decoderNumber,
    DateTime? createdAt,
  }) {
    return UserFavoriteDecoderDto(
      userId: userId ?? this.userId,
      decoderNumber: decoderNumber ?? this.decoderNumber,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'UserFavoriteDecoderDto{userId: $userId, decoderNumber: $decoderNumber, createdAt: $createdAt}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserFavoriteDecoderDto &&
        other.userId == userId &&
        other.decoderNumber == decoderNumber &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(userId, decoderNumber, createdAt);
  }
}
