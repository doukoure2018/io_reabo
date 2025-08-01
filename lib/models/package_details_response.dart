// 2. package_details_response.dart
class PackageDetailsResponse {
  final String packageId;
  final List<OptionDetail> options;
  final List<PeriodDetail> periods;

  PackageDetailsResponse({
    required this.packageId,
    required this.options,
    required this.periods,
  });

  factory PackageDetailsResponse.fromJson(Map<String, dynamic> json) {
    return PackageDetailsResponse(
      packageId: json['packageId'] ?? '',
      options: (json['options'] as List<dynamic>?)
              ?.map((e) => OptionDetail.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      periods: (json['periods'] as List<dynamic>?)
              ?.map((e) => PeriodDetail.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'packageId': packageId,
      'options': options.map((e) => e.toJson()).toList(),
      'periods': periods.map((e) => e.toJson()).toList(),
    };
  }

  @override
  String toString() {
    return 'PackageDetailsResponse(packageId: $packageId, options: $options, periods: $periods)';
  }
}

// Nested class: OptionDetail
class OptionDetail {
  final String name;
  final String price;

  OptionDetail({
    required this.name,
    required this.price,
  });

  factory OptionDetail.fromJson(Map<String, dynamic> json) {
    return OptionDetail(
      name: json['name'] ?? '',
      price: json['price'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'price': price,
    };
  }

  @override
  String toString() {
    return 'OptionDetail(name: $name, price: $price)';
  }
}

// Nested class: PeriodDetail
class PeriodDetail {
  final String duration;
  final String price;

  PeriodDetail({
    required this.duration,
    required this.price,
  });

  factory PeriodDetail.fromJson(Map<String, dynamic> json) {
    return PeriodDetail(
      duration: json['duration'] ?? '',
      price: json['price'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'duration': duration,
      'price': price,
    };
  }

  @override
  String toString() {
    return 'PeriodDetail(duration: $duration, price: $price)';
  }
}
