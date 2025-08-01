import 'package:flutter/material.dart';
import 'package:io_reabo/models/language.option.dart';
import 'package:io_reabo/models/package_dto.dart';
import 'package:io_reabo/models/package_details_response.dart';
import 'package:io_reabo/models/subscription.duration.model.dart';
import 'package:io_reabo/models/subscription_models.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/profilpage/widgets/subscription_summary_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class SubscriptionSelectionView extends StatefulWidget {
  static const String routeName = '/subscription-selection';

  final String decoderNumber;

  const SubscriptionSelectionView({
    super.key,
    required this.decoderNumber,
  });

  @override
  State<SubscriptionSelectionView> createState() =>
      _SubscriptionSelectionViewState();
}

class _SubscriptionSelectionViewState extends State<SubscriptionSelectionView>
    with SingleTickerProviderStateMixin {
  // Animation controller
  late AnimationController _animationController;

  // Backend data
  List<PackageDto> _packages = [];
  PackageDetailsResponse? _packageDetails;

  // Loading states
  bool _isLoadingPackages = true;
  bool _isLoadingDetails = false;
  String? _errorMessage;

  // Selected items
  PackageDto? _selectedPackage;
  OptionDetail? _selectedOption;
  PeriodDetail? _selectedPeriod;

  // Gestion de la sélection
  final SubscriptionSelection _selection = SubscriptionSelection();

  // Crédit utilisateur
  double _userCredit = 0.0;
  bool _isLoadingCredit = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _loadPackages();
    _loadUserCredit();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadUserCredit() async {
    setState(() {
      _isLoadingCredit = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final creditData = await authProvider.getCurrentUserCredit();

      if (mounted) {
        setState(() {
          // Extraire le montant du crédit depuis la réponse
          _userCredit = _extractCreditAmount(creditData);
          _isLoadingCredit = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _userCredit = 0.0;
          _isLoadingCredit = false;
        });
        print('Erreur lors du chargement du crédit: $e');
      }
    }
  }

  double _extractCreditAmount(Map<String, dynamic> creditData) {
    // La structure exacte dépend de votre API
    // Ajustez selon la structure réelle de la réponse
    if (creditData.containsKey('amount')) {
      return double.tryParse(creditData['amount'].toString()) ?? 0.0;
    } else if (creditData.containsKey('balance')) {
      return double.tryParse(creditData['balance'].toString()) ?? 0.0;
    } else if (creditData.containsKey('credit')) {
      return double.tryParse(creditData['credit'].toString()) ?? 0.0;
    }

    // Si la structure est différente, parcourir les clés
    for (var value in creditData.values) {
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) return parsed;
      }
    }

    return 0.0;
  }

  Future<void> _loadPackages() async {
    setState(() {
      _isLoadingPackages = true;
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final packages = await authProvider.getAllPackages();

      if (mounted) {
        setState(() {
          _packages = packages;
          _isLoadingPackages = false;
        });
        _animationController.forward();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingPackages = false;
          _errorMessage =
              'Erreur lors du chargement des packages: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _loadPackageDetails(String packageId) async {
    setState(() {
      _isLoadingDetails = true;
      _errorMessage = null;
      _packageDetails = null;
      _selectedOption = null;
      _selectedPeriod = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final packageDetails = await authProvider.getPackagesById(packageId);

      if (mounted) {
        setState(() {
          _packageDetails = packageDetails;
          _isLoadingDetails = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingDetails = false;
          _errorMessage =
              'Erreur lors du chargement des détails: ${e.toString()}';
        });
      }
    }
  }

  String _mapLanguageOptionToDatabase(String backendLanguageOption) {
    // Convert display name to database ID
    switch (backendLanguageOption.toUpperCase()) {
      case 'CHARME':
        return 'charme';
      case 'ENGLISH PLUS':
        return 'english_plus';
      case 'SANS OPTION':
        return 'sans_option';
      default:
        return backendLanguageOption.toLowerCase().replaceAll(' ', '_');
    }
  }

  double _extractPrice(String priceString) {
    String cleanPrice = priceString.replaceAll(RegExp(r'[^0-9,.]'), '');
    cleanPrice = cleanPrice.replaceAll(',', '');
    return double.tryParse(cleanPrice) ?? 0.0;
  }

  void _updateSelectionOption(OptionDetail option) {
    String databaseLanguageId = _mapLanguageOptionToDatabase(option.name);

    _selection.selectedLanguageOption = LanguageOption(
      id: databaseLanguageId,
      name: option.name,
      displayName: option.name,
    );

    _selection.optionPrice = _extractPrice(option.price);
    _calculateTotalPrice();
  }

  void _updateSelectionPeriod(PeriodDetail period) {
    int months = period.duration.contains('3') ? 3 : 1;
    String durationId = months == 1 ? '1_month' : '3_months';

    _selection.selectedDuration = SubscriptionDuration(
      id: durationId,
      name: period.duration.replaceAll(' =', ''),
      months: months,
    );

    _selection.basePeriodPrice = _extractPrice(period.price);
    _calculateTotalPrice();
  }

  void _calculateTotalPrice() {
    if (_selection.selectedDuration != null && _selection.basePeriodPrice > 0) {
      double totalPrice = _selection.basePeriodPrice;

      if (_selection.selectedLanguageOption != null &&
          _selection.selectedLanguageOption!.id != 'sans_option' &&
          _selection.optionPrice > 0) {
        int months = _selection.selectedDuration!.months;
        double totalOptionPrice = _selection.optionPrice * months;
        totalPrice += totalOptionPrice;
      }

      _selection.selectedPrice = totalPrice;
    }
  }

  void _setNoOptionSelected() {
    _selection.selectedLanguageOption = LanguageOption(
      id: 'sans_option',
      name: 'SANS OPTION',
      displayName: 'Sans option',
    );
    _selection.optionPrice = 0.0;
    _calculateTotalPrice();
  }

  void _resetSelection() {
    setState(() {
      _selectedPackage = null;
      _selectedOption = null;
      _selectedPeriod = null;
      _packageDetails = null;
      _selection.reset();
    });
  }

  bool _isSelectionComplete() {
    return _selectedPackage != null &&
        _selectedPeriod != null &&
        _selection.selectedPrice > 0;
  }

  bool _hasEnoughCredit() {
    return _userCredit >= _selection.selectedPrice;
  }

  void _handleContinue() {
    if (_isSelectionComplete()) {
      // Vérifier le crédit
      if (!_hasEnoughCredit()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'Vous n\'avez pas assez de crédit pour passer le réabonnement'),
            backgroundColor: ColorManager.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            action: SnackBarAction(
              label: 'Recharger',
              textColor: ColorManager.white,
              onPressed: () {
                // TODO: Naviguer vers la page de recharge
              },
            ),
          ),
        );
        return;
      }

      if (_selectedOption == null) {
        _setNoOptionSelected();
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SubscriptionSummaryView(
            selection: _selection,
            decoderNumber: widget.decoderNumber,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              const Text('Veuillez sélectionner un package et une période'),
          backgroundColor: ColorManager.secondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightBlue,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildDecoderInfo(),
            Expanded(
              child: _isLoadingPackages
                  ? Center(
                      child: CircularProgressIndicator(
                        color: ColorManager.secondary,
                      ),
                    )
                  : _errorMessage != null
                      ? _buildErrorWidget()
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildProgressIndicatorCompact(),
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPackageSection(),
                                    if (_selectedPackage != null) ...[
                                      const SizedBox(height: 24),
                                      if (_isLoadingDetails)
                                        Center(
                                          child: Padding(
                                            padding: const EdgeInsets.all(32),
                                            child: CircularProgressIndicator(
                                              color: ColorManager.secondary,
                                            ),
                                          ),
                                        )
                                      else if (_packageDetails != null) ...[
                                        _buildOptionsSection(),
                                        const SizedBox(height: 24),
                                        _buildDurationSection(),
                                      ],
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ColorManager.primary,
            ColorManager.darkPrimary,
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: ColorManager.primary.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: ColorManager.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: ColorManager.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sélection de l\'abonnement',
                  style: TextStyle(
                    color: ColorManager.white,
                    fontSize: FontSize.s20,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
                Text(
                  'Canal+',
                  style: TextStyle(
                    color: ColorManager.white.withValues(alpha: 0.8),
                    fontSize: FontSize.s14,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [ColorManager.secondary, ColorManager.mediumBlue],
              ),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(Icons.refresh_rounded, color: ColorManager.white),
              onPressed: _resetSelection,
              tooltip: 'Réinitialiser',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDecoderInfo() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorManager.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [ColorManager.secondary, ColorManager.mediumBlue],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.tv_rounded,
              color: ColorManager.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Décodeur sélectionné',
                style: TextStyle(
                  color: ColorManager.grey,
                  fontSize: FontSize.s12,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.decoderNumber,
                style: TextStyle(
                  color: ColorManager.darkPrimary,
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.semiBold,
                  fontFamily: FontConstants.fontFamily,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: Text(
              'Changer',
              style: TextStyle(
                color: ColorManager.secondary,
                fontSize: FontSize.s13,
                fontWeight: FontWeightManager.medium,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicatorCompact() {
    final steps = [
      {'label': 'Package', 'icon': Icons.inventory_2_rounded, 'active': true},
      {
        'label': 'Options',
        'icon': Icons.add_circle_outline_rounded,
        'active': _selectedPackage != null
      },
      {
        'label': 'Durée',
        'icon': Icons.schedule_rounded,
        'active': _packageDetails != null
      },
    ];

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (index) {
          if (index.isOdd) {
            // Ligne de connexion
            final stepIndex = index ~/ 2;
            final isCompleted = stepIndex == 0 && _selectedPackage != null ||
                stepIndex == 1 && _selectedOption != null;

            return Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  gradient: isCompleted
                      ? LinearGradient(
                          colors: [
                            ColorManager.secondary,
                            ColorManager.mediumBlue.withValues(alpha: 0.5),
                          ],
                        )
                      : null,
                  color: !isCompleted
                      ? ColorManager.grey.withValues(alpha: 0.2)
                      : null,
                ),
              ),
            );
          }

          // Étape
          final stepIndex = index ~/ 2;
          final step = steps[stepIndex];
          final isActive = step['active'] as bool;
          final isCompleted = stepIndex == 0 && _selectedPackage != null ||
              stepIndex == 1 && _selectedOption != null ||
              stepIndex == 2 && _selectedPeriod != null;

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: isCompleted || isActive
                      ? LinearGradient(
                          colors: [
                            ColorManager.secondary,
                            ColorManager.mediumBlue
                          ],
                        )
                      : null,
                  color: !isCompleted && !isActive
                      ? ColorManager.grey.withValues(alpha: 0.3)
                      : null,
                  shape: BoxShape.circle,
                  boxShadow: isCompleted || isActive
                      ? [
                          BoxShadow(
                            color:
                                ColorManager.secondary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: isCompleted
                      ? Icon(
                          Icons.check_rounded,
                          color: ColorManager.white,
                          size: 20,
                        )
                      : Icon(
                          step['icon'] as IconData,
                          color:
                              isActive ? ColorManager.white : ColorManager.grey,
                          size: 18,
                        ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                step['label'] as String,
                style: TextStyle(
                  color:
                      isActive ? ColorManager.darkPrimary : ColorManager.grey,
                  fontSize: FontSize.s11,
                  fontWeight: isActive
                      ? FontWeightManager.semiBold
                      : FontWeightManager.medium,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildPackageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ColorManager.primary, ColorManager.darkPrimary],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.inventory_2_rounded,
                color: ColorManager.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Choisir votre offre',
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s18,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: _packages.asMap().entries.map((entry) {
                final index = entry.key;
                final package = entry.value;
                final isSelected = _selectedPackage?.id == package.id;

                return TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: 200 + (index * 100)),
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: Opacity(
                        opacity: value,
                        child: _buildPackageCard(
                          package: package,
                          isSelected: isSelected,
                          onTap: () {
                            setState(() {
                              _selectedPackage = package;
                              _selection.selectedPackage = PackageDto(
                                id: package.id ?? '',
                                name: package.name ?? package.displayName,
                                displayName: package.displayName,
                              );
                            });
                            if (package.id != null) {
                              _loadPackageDetails(package.id!);
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPackageCard({
    required PackageDto package,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? ColorManager.secondary
                : ColorManager.lightGrey.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? ColorManager.secondary.withValues(alpha: 0.2)
                  : ColorManager.grey.withValues(alpha: 0.08),
              blurRadius: isSelected ? 15 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 12),
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.tv_rounded,
              color: isSelected ? ColorManager.secondary : ColorManager.grey,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              package.displayName,
              style: TextStyle(
                color: isSelected
                    ? ColorManager.secondary
                    : ColorManager.darkPrimary,
                fontSize: FontSize.s15,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsSection() {
    if (_packageDetails == null || _packageDetails!.options.isEmpty) {
      return Container();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ColorManager.secondary, ColorManager.mediumBlue],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.add_circle_outline_rounded,
                color: ColorManager.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Options disponibles',
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s18,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: ColorManager.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Optionnel',
                style: TextStyle(
                  color: ColorManager.secondary,
                  fontSize: FontSize.s11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_selectedOption == null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ColorManager.secondary.withValues(alpha: 0.1),
                  ColorManager.mediumBlue.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: ColorManager.secondary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: ColorManager.secondary,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Aucune option sélectionnée - Le prix de base sera appliqué',
                    style: TextStyle(
                      color: ColorManager.darkGrey,
                      fontSize: FontSize.s13,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                ),
              ],
            ),
          ),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.0,
          children: _packageDetails!.options.map((option) {
            final isSelected = _selectedOption?.name == option.name;
            return _buildOptionCard(
              option: option,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (_selectedOption?.name == option.name) {
                    _selectedOption = null;
                    _selection.selectedLanguageOption = null;
                    _selection.optionPrice = 0.0;
                    _calculateTotalPrice();
                  } else {
                    _selectedOption = option;
                    _updateSelectionOption(option);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildOptionCard({
    required OptionDetail option,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? ColorManager.secondary
                : ColorManager.lightGrey.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? ColorManager.secondary.withValues(alpha: 0.15)
                  : ColorManager.grey.withValues(alpha: 0.05),
              blurRadius: isSelected ? 12 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  color:
                      isSelected ? ColorManager.secondary : ColorManager.grey,
                  size: 24,
                  key: ValueKey(isSelected),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                option.name,
                style: TextStyle(
                  color: isSelected
                      ? ColorManager.secondary
                      : ColorManager.darkPrimary,
                  fontSize: FontSize.s13,
                  fontWeight: isSelected
                      ? FontWeightManager.semiBold
                      : FontWeightManager.medium,
                  fontFamily: FontConstants.fontFamily,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? ColorManager.secondary.withValues(alpha: 0.1)
                      : ColorManager.lightBlue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  option.price,
                  style: TextStyle(
                    color: isSelected
                        ? ColorManager.secondary
                        : ColorManager.darkGrey,
                    fontSize: FontSize.s11,
                    fontWeight: FontWeightManager.semiBold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDurationSection() {
    if (_packageDetails == null || _packageDetails!.periods.isEmpty) {
      return Container();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ColorManager.primary, ColorManager.darkPrimary],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.schedule_rounded,
                color: ColorManager.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Durée de l\'abonnement',
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s18,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: _packageDetails!.periods.map((period) {
            final isSelected = _selectedPeriod?.duration == period.duration;
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(
                  right: period != _packageDetails!.periods.last ? 12 : 0,
                ),
                child: _buildDurationCard(
                  period: period,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      _selectedPeriod = period;
                      _updateSelectionPeriod(period);
                    });
                  },
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDurationCard({
    required PeriodDetail period,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [ColorManager.secondary, ColorManager.mediumBlue],
                )
              : null,
          color: isSelected ? null : ColorManager.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : ColorManager.lightGrey.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? ColorManager.secondary.withValues(alpha: 0.3)
                  : ColorManager.grey.withValues(alpha: 0.08),
              blurRadius: isSelected ? 20 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? ColorManager.white.withValues(alpha: 0.9)
                    : ColorManager.lightBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'DURÉE',
                style: TextStyle(
                  color: isSelected
                      ? ColorManager.secondary
                      : ColorManager.darkGrey,
                  fontSize: FontSize.s10,
                  fontWeight: FontWeightManager.bold,
                  fontFamily: FontConstants.fontFamily,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Icon(
              Icons.calendar_month_rounded,
              color: isSelected ? ColorManager.white : ColorManager.secondary,
              size: 28,
            ),
            const SizedBox(height: 8),
            Text(
              period.duration.replaceAll(' =', ''),
              style: TextStyle(
                color:
                    isSelected ? ColorManager.white : ColorManager.darkPrimary,
                fontSize: FontSize.s15,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? ColorManager.white.withValues(alpha: 0.2)
                    : ColorManager.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                period.price,
                style: TextStyle(
                  color:
                      isSelected ? ColorManager.white : ColorManager.secondary,
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.bold,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: ColorManager.grey.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ColorManager.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                color: ColorManager.error,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Erreur',
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s18,
                fontWeight: FontWeightManager.semiBold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Une erreur est survenue',
              style: TextStyle(
                color: ColorManager.grey,
                fontSize: FontSize.s14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadPackages,
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.secondary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Réessayer',
                style: TextStyle(
                  color: ColorManager.white,
                  fontSize: FontSize.s14,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final canContinue = _isSelectionComplete() && _hasEnoughCredit();
    final showCreditWarning = _isSelectionComplete() && !_hasEnoughCredit();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ColorManager.white,
        boxShadow: [
          BoxShadow(
            color: ColorManager.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Affichage du crédit disponible
            if (!_isLoadingCredit && _selection.selectedPrice > 0)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: ColorManager.lightBlue,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ColorManager.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_rounded,
                          color: ColorManager.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Crédit disponible',
                          style: TextStyle(
                            color: ColorManager.darkGrey,
                            fontSize: FontSize.s13,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${_userCredit.toStringAsFixed(0)} GNF',
                      style: TextStyle(
                        color: ColorManager.primary,
                        fontSize: FontSize.s15,
                        fontWeight: FontWeightManager.semiBold,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ],
                ),
              ),

            // Affichage du total à payer
            if (_selection.selectedPrice > 0)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      showCreditWarning
                          ? ColorManager.error.withValues(alpha: 0.1)
                          : ColorManager.secondary.withValues(alpha: 0.1),
                      showCreditWarning
                          ? ColorManager.error.withValues(alpha: 0.05)
                          : ColorManager.mediumBlue.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: showCreditWarning
                        ? ColorManager.error.withValues(alpha: 0.3)
                        : ColorManager.secondary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.receipt_long_rounded,
                              color: showCreditWarning
                                  ? ColorManager.error
                                  : ColorManager.secondary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Total à payer',
                              style: TextStyle(
                                color: ColorManager.darkGrey,
                                fontSize: FontSize.s14,
                                fontFamily: FontConstants.fontFamily,
                              ),
                            ),
                          ],
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            '${_selection.selectedPrice.toStringAsFixed(0)} GNF',
                            key: ValueKey(_selection.selectedPrice),
                            style: TextStyle(
                              color: showCreditWarning
                                  ? ColorManager.error
                                  : ColorManager.secondary,
                              fontSize: FontSize.s18,
                              fontWeight: FontWeightManager.bold,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (showCreditWarning) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: ColorManager.error,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Crédit insuffisant pour cette transaction',
                              style: TextStyle(
                                color: ColorManager.error,
                                fontSize: FontSize.s12,
                                fontFamily: FontConstants.fontFamily,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

            // Boutons d'action
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: ColorManager.primary,
                        width: 1.5,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Précédent',
                      style: TextStyle(
                        color: ColorManager.primary,
                        fontSize: FontSize.s15,
                        fontWeight: FontWeightManager.medium,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: ElevatedButton(
                      onPressed:
                          _isSelectionComplete() ? _handleContinue : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canContinue
                            ? ColorManager.secondary
                            : ColorManager.grey.withValues(alpha: 0.3),
                        disabledBackgroundColor:
                            ColorManager.grey.withValues(alpha: 0.3),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: canContinue ? 3 : 0,
                        shadowColor:
                            ColorManager.secondary.withValues(alpha: 0.3),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            showCreditWarning ? 'Recharger' : 'Continuer',
                            style: TextStyle(
                              color: ColorManager.white,
                              fontSize: FontSize.s15,
                              fontWeight: FontWeightManager.semiBold,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          if (canContinue || showCreditWarning) ...[
                            const SizedBox(width: 8),
                            Icon(
                              showCreditWarning
                                  ? Icons.account_balance_wallet_rounded
                                  : Icons.arrow_forward_rounded,
                              color: ColorManager.white,
                              size: 18,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
