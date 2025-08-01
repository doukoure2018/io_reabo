class DisplayPackageDto {
  final String typeInfo;
  final String valeur;

  const DisplayPackageDto({
    required this.typeInfo,
    required this.valeur,
  });

  factory DisplayPackageDto.fromJson(Map<String, dynamic> json) {
    return DisplayPackageDto(
      typeInfo: json['typeInfo'] ?? '',
      valeur: json['valeur'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'typeInfo': typeInfo,
      'valeur': valeur,
    };
  }

  DisplayPackageDto copyWith({
    String? typeInfo,
    String? valeur,
  }) {
    return DisplayPackageDto(
      typeInfo: typeInfo ?? this.typeInfo,
      valeur: valeur ?? this.valeur,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is DisplayPackageDto &&
        other.typeInfo == typeInfo &&
        other.valeur == valeur;
  }

  @override
  int get hashCode => typeInfo.hashCode ^ valeur.hashCode;

  @override
  String toString() {
    return 'DisplayPackageDto(typeInfo: $typeInfo, valeur: $valeur)';
  }
}
