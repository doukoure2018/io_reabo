class PackageDto {
  final String? id;
  final String? name; // Peut être null selon votre API
  final String displayName;
  final String? description;
  final bool? isActive; // Peut être null selon votre API
  final DateTime? createdAt;

  const PackageDto({
    this.id,
    this.name,
    required this.displayName,
    this.description,
    this.isActive,
    this.createdAt,
  });

  // Factory constructor pour créer depuis JSON
  factory PackageDto.fromJson(Map<String, dynamic> json) {
    return PackageDto(
      id: json['id'] as String?,
      name: json['name'] as String?, // Gérer null
      displayName: json['displayName'] as String? ??
          json['display_name'] as String? ??
          '', // Valeur par défaut si null
      description: json['description'] as String?,
      isActive: json['isActive'] as bool? ?? json['is_active'] as bool?,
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
      'id': id,
      'name': name,
      'displayName': displayName,
      'description': description,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  // Méthode copyWith pour l'immutabilité
  PackageDto copyWith({
    String? id,
    String? name,
    String? displayName,
    String? description,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return PackageDto(
      id: id ?? this.id,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'PackageDto{id: $id, name: $name, displayName: $displayName, description: $description, isActive: $isActive, createdAt: $createdAt}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PackageDto &&
        other.id == id &&
        other.name == name &&
        other.displayName == displayName &&
        other.description == description &&
        other.isActive == isActive &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(id, name, displayName, description, isActive, createdAt);
  }
}
