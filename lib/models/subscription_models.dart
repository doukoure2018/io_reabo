// models/subscription_models.dart
import 'package:io_reabo/models/language.option.dart';
import 'package:io_reabo/models/package_dto.dart';
import 'package:io_reabo/models/subscription.duration.model.dart';

class SubscriptionSelection {
  PackageDto? selectedPackage;
  LanguageOption? selectedLanguageOption;
  SubscriptionDuration? selectedDuration;
  double basePeriodPrice = 0.0;
  double optionPrice = 0.0;
  double selectedPrice = 0.0;

  void reset() {
    selectedPackage = null;
    selectedLanguageOption = null;
    selectedDuration = null;
    basePeriodPrice = 0.0;
    optionPrice = 0.0;
    selectedPrice = 0.0;
  }

  String formatPrice(double price) {
    return '${price.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]} ')} GNF';
  }
}
