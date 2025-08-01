import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:io_reabo/models/transactionDto.dart';
import 'package:io_reabo/models/user_favorite_decoder_dto.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/profilpage/widgets/subscription_selection_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class DecoderInputView extends StatefulWidget {
  static const String routeName = '/decoder-input';
  const DecoderInputView({super.key});

  @override
  State<DecoderInputView> createState() => _DecoderInputViewState();
}

class _DecoderInputViewState extends State<DecoderInputView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _decoderController = TextEditingController();
  final FocusNode _decoderFocusNode = FocusNode();
  List<UserFavoriteDecoderDto> _favoriteDecoders = [];
  List<TransactionDto> _transactions = [];
  bool _isValidDecoder = false;
  bool _isLoadingFavorites = false;
  bool _isLoadingTransactions = false;
  bool _isAddingFavorite = false;
  String? _errorMessage;
  String? _transactionErrorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _decoderController.addListener(_validateDecoder);
    _loadFavoriteDecoders();

    // Charger les transactions quand l'onglet historique est sélectionné
    _tabController.addListener(() {
      if (_tabController.index == 1 && _transactions.isEmpty) {
        _loadTransactions();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _decoderController.dispose();
    _decoderFocusNode.dispose();
    super.dispose();
  }

  void _validateDecoder() {
    final text = _decoderController.text.trim();
    setState(() {
      // Validation: exactement 14 chiffres
      _isValidDecoder = text.length == 14 && RegExp(r'^[0-9]+$').hasMatch(text);
    });
  }

  Future<void> _loadFavoriteDecoders() async {
    setState(() {
      _isLoadingFavorites = true;
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final favorites = await authProvider.getCurrentUserFavoriteDecoders();

      if (mounted) {
        setState(() {
          _favoriteDecoders = favorites;
          _isLoadingFavorites = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingFavorites = false;
          _errorMessage = 'Erreur lors du chargement des favoris';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: ColorManager.error,
          ),
        );
      }
    }
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoadingTransactions = true;
      _transactionErrorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final transactions = await authProvider.getAllTransactions();

      if (mounted) {
        setState(() {
          _transactions = transactions;
          _isLoadingTransactions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingTransactions = false;
          _transactionErrorMessage =
              'Erreur lors du chargement de l\'historique';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: ColorManager.error,
          ),
        );
      }
    }
  }

  Future<void> _addToFavorites(String decoderNumber) async {
    setState(() {
      _isAddingFavorite = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = await authProvider.getCurrentUserId();

      if (userId == null) {
        throw Exception('ID utilisateur non trouvé');
      }

      final favoriteDecoder = UserFavoriteDecoderDto(
        userId: userId,
        decoderNumber: decoderNumber,
      );

      await authProvider.addUserFavoriteDecoder(favoriteDecoder);

      // Recharger la liste des favoris
      await _loadFavoriteDecoders();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Décodeur ajouté aux favoris'),
            backgroundColor: ColorManager.secondary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: ColorManager.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAddingFavorite = false;
        });
      }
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
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPaymentTab(),
                  _buildHistoryTab(),
                ],
              ),
            ),
            _buildBottomButtons(),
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
                  'Canal+',
                  style: TextStyle(
                    color: ColorManager.white,
                    fontSize: FontSize.s20,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
                Text(
                  'Gérez votre abonnement',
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [ColorManager.secondary, ColorManager.mediumBlue],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.tv_rounded,
              color: ColorManager.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(4),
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
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: LinearGradient(
            colors: [ColorManager.secondary, ColorManager.mediumBlue],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: ColorManager.secondary.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: ColorManager.white,
        unselectedLabelColor: ColorManager.darkGrey,
        labelStyle: TextStyle(
          fontSize: FontSize.s15,
          fontWeight: FontWeightManager.semiBold,
          fontFamily: FontConstants.fontFamily,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: FontSize.s15,
          fontWeight: FontWeightManager.medium,
          fontFamily: FontConstants.fontFamily,
        ),
        tabs: const [
          Tab(text: 'Paiement'),
          Tab(text: 'Historique'),
        ],
      ),
    );
  }

  Widget _buildPaymentTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDecoderInputSection(),
          const SizedBox(height: 24),
          _buildFavoritesSection(),
        ],
      ),
    );
  }

  Widget _buildDecoderInputSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ColorManager.primary.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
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
                  Icons.pin_rounded,
                  color: ColorManager.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Numéro de décodeur',
                style: TextStyle(
                  color: ColorManager.darkPrimary,
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.semiBold,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: ColorManager.lightBlue.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _decoderFocusNode.hasFocus
                    ? ColorManager.secondary
                    : _isValidDecoder && _decoderController.text.isNotEmpty
                        ? Colors.green
                        : Colors.transparent,
                width: 2,
              ),
            ),
            child: TextField(
              controller: _decoderController,
              focusNode: _decoderFocusNode,
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s16,
                fontFamily: FontConstants.fontFamily,
                fontWeight: FontWeightManager.medium,
                letterSpacing: 1.5,
              ),
              decoration: InputDecoration(
                hintText: 'Entrez les 14 chiffres',
                hintStyle: TextStyle(
                  color: ColorManager.grey,
                  fontSize: FontSize.s15,
                  fontFamily: FontConstants.fontFamily,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
                prefixIcon: Container(
                  margin: const EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.credit_card_rounded,
                    color: ColorManager.secondary,
                    size: 22,
                  ),
                ),
                suffixIcon: _decoderController.text.isNotEmpty
                    ? Container(
                        margin: const EdgeInsets.only(right: 8),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Icon(
                            _isValidDecoder
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            color: _isValidDecoder
                                ? Colors.green
                                : ColorManager.error,
                            size: 22,
                            key: ValueKey(_isValidDecoder),
                          ),
                        ),
                      )
                    : null,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                LengthLimitingTextInputFormatter(14),
              ],
              keyboardType: TextInputType.number,
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          if (_decoderController.text.isNotEmpty && !_isValidDecoder)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: ColorManager.error,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Le numéro doit contenir exactement 14 chiffres',
                    style: TextStyle(
                      color: ColorManager.error,
                      fontSize: FontSize.s12,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          _buildDecoderInfo(),
        ],
      ),
    );
  }

  Widget _buildDecoderInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ColorManager.secondary.withValues(alpha: 0.1),
            ColorManager.mediumBlue.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ColorManager.secondary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.help_outline_rounded,
                  color: ColorManager.secondary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Où trouver votre numéro ?',
                style: TextStyle(
                  color: ColorManager.darkPrimary,
                  fontSize: FontSize.s14,
                  fontWeight: FontWeightManager.semiBold,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoItem(
              'Sur l\'étiquette de votre décodeur Canal+', Icons.label_rounded),
          _buildInfoItem(
              'Menu Paramètres > Informations système', Icons.settings_rounded),
          _buildInfoItem(
              'Sur votre facture d\'abonnement', Icons.receipt_rounded),
          _buildInfoItem(
              'Contient exactement 14 chiffres', Icons.numbers_rounded),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            color: ColorManager.mediumBlue,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: ColorManager.darkGrey,
                fontSize: FontSize.s13,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoritesSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ColorManager.grey.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          ColorManager.secondary,
                          ColorManager.mediumBlue
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      color: ColorManager.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Mes favoris',
                    style: TextStyle(
                      color: ColorManager.darkPrimary,
                      fontSize: FontSize.s16,
                      fontWeight: FontWeightManager.semiBold,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                ],
              ),
              if (_favoriteDecoders.isNotEmpty)
                TextButton(
                  onPressed: _showManageFavoritesDialog,
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  child: Text(
                    'Gérer',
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
          const SizedBox(height: 16),
          if (_isLoadingFavorites)
            Center(
              child: CircularProgressIndicator(
                color: ColorManager.secondary,
              ),
            )
          else if (_errorMessage != null)
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: ColorManager.error,
                    size: 48,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage!,
                    style: TextStyle(color: ColorManager.error),
                  ),
                  TextButton(
                    onPressed: _loadFavoriteDecoders,
                    child: Text(
                      'Réessayer',
                      style: TextStyle(color: ColorManager.secondary),
                    ),
                  ),
                ],
              ),
            )
          else if (_favoriteDecoders.isEmpty)
            _buildEmptyFavorites()
          else
            _buildFavoritesList(),
        ],
      ),
    );
  }

  Widget _buildEmptyFavorites() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: ColorManager.lightBlue.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ColorManager.lightBlue.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ColorManager.secondary.withValues(alpha: 0.1),
                  ColorManager.mediumBlue.withValues(alpha: 0.1),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.favorite_border_rounded,
              color: ColorManager.secondary,
              size: 48,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun décodeur favori',
            style: TextStyle(
              color: ColorManager.darkPrimary,
              fontSize: FontSize.s16,
              fontWeight: FontWeightManager.semiBold,
              fontFamily: FontConstants.fontFamily,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez vos décodeurs fréquemment\nutilisés pour un accès rapide',
            style: TextStyle(
              color: ColorManager.grey,
              fontSize: FontSize.s13,
              fontFamily: FontConstants.fontFamily,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFavoritesList() {
    return Column(
      children: _favoriteDecoders.map((favorite) {
        final isSelected = _decoderController.text == favorite.decoderNumber;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    colors: [
                      ColorManager.secondary.withValues(alpha: 0.1),
                      ColorManager.mediumBlue.withValues(alpha: 0.1),
                    ],
                  )
                : null,
            color: isSelected
                ? null
                : ColorManager.lightBlue.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? ColorManager.secondary
                  : ColorManager.lightBlue.withValues(alpha: 0.5),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                setState(() {
                  _decoderController.text = favorite.decoderNumber;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? ColorManager.secondary.withValues(alpha: 0.2)
                            : ColorManager.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.tv_rounded,
                        color: isSelected
                            ? ColorManager.secondary
                            : ColorManager.darkGrey,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            favorite.decoderNumber,
                            style: TextStyle(
                              color: ColorManager.darkPrimary,
                              fontSize: FontSize.s14,
                              fontWeight: FontWeightManager.semiBold,
                              fontFamily: FontConstants.fontFamily,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Décodeur Canal+',
                            style: TextStyle(
                              color: ColorManager.grey,
                              fontSize: FontSize.s12,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: isSelected
                          ? ColorManager.secondary
                          : ColorManager.grey,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHistoryTab() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ColorManager.grey.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header avec bouton refresh
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          ColorManager.primary,
                          ColorManager.darkPrimary
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.history_rounded,
                      color: ColorManager.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Historique',
                    style: TextStyle(
                      color: ColorManager.darkPrimary,
                      fontSize: FontSize.s18,
                      fontWeight: FontWeightManager.semiBold,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: ColorManager.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  onPressed: _isLoadingTransactions ? null : _loadTransactions,
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: _isLoadingTransactions
                        ? ColorManager.grey
                        : ColorManager.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Contenu
          Expanded(
            child: _isLoadingTransactions
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: ColorManager.secondary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Chargement de l\'historique...',
                          style: TextStyle(
                            color: ColorManager.grey,
                            fontSize: FontSize.s14,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                      ],
                    ),
                  )
                : _transactionErrorMessage != null
                    ? _buildErrorState()
                    : _transactions.isEmpty
                        ? _buildEmptyHistoryState()
                        : _buildTransactionsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
              _transactionErrorMessage!,
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s16,
                fontWeight: FontWeightManager.medium,
                fontFamily: FontConstants.fontFamily,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadTransactions,
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.error,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyHistoryState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    ColorManager.secondary.withValues(alpha: 0.1),
                    ColorManager.mediumBlue.withValues(alpha: 0.1),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                color: ColorManager.secondary,
                size: 64,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Aucune transaction',
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s18,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Vos transactions apparaîtront ici\naprès votre premier paiement',
              style: TextStyle(
                color: ColorManager.grey,
                fontSize: FontSize.s14,
                fontFamily: FontConstants.fontFamily,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsList() {
    // Trier les transactions par date (plus récentes d'abord)
    final sortedTransactions = List<TransactionDto>.from(_transactions)
      ..sort((a, b) {
        if (a.transactionDate == null && b.transactionDate == null) return 0;
        if (a.transactionDate == null) return 1;
        if (b.transactionDate == null) return -1;
        return b.transactionDate!.compareTo(a.transactionDate!);
      });

    return Column(
      children: [
        // Statistiques en en-tête
        _buildTransactionStats(),
        const SizedBox(height: 20),

        // Liste des transactions
        Expanded(
          child: ListView.builder(
            itemCount: sortedTransactions.length,
            itemBuilder: (context, index) {
              return _buildTransactionItem(sortedTransactions[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionStats() {
    final totalAmount = _transactions.fold<double>(
      0.0,
      (sum, transaction) => sum + (transaction.amountGnf?.toDouble() ?? 0.0),
    );

    final thisMonthTransactions = _transactions.where((t) {
      if (t.transactionDate == null) return false;
      final now = DateTime.now();
      final transactionDate = t.transactionDate!;
      return transactionDate.year == now.year &&
          transactionDate.month == now.month;
    }).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ColorManager.primary.withValues(alpha: 0.1),
            ColorManager.secondary.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ColorManager.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      color: ColorManager.secondary,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Total dépensé',
                      style: TextStyle(
                        color: ColorManager.grey,
                        fontSize: FontSize.s12,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${NumberFormat('#,###').format(totalAmount)} GNF',
                  style: TextStyle(
                    color: ColorManager.darkPrimary,
                    fontSize: FontSize.s18,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: ColorManager.lightGrey.withValues(alpha: 0.3),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      color: ColorManager.primary,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Ce mois',
                      style: TextStyle(
                        color: ColorManager.grey,
                        fontSize: FontSize.s12,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$thisMonthTransactions transactions',
                  style: TextStyle(
                    color: ColorManager.darkPrimary,
                    fontSize: FontSize.s16,
                    fontWeight: FontWeightManager.semiBold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(TransactionDto transaction) {
    String formattedDate = 'Date inconnue';
    if (transaction.transactionDate != null) {
      final date = transaction.transactionDate!;
      final day = date.day.toString().padLeft(2, '0');
      final month = _getMonthName(date.month);
      final year = date.year.toString();
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      formattedDate = '$day $month $year à $hour:$minute';
    }

    final amount = transaction.amountGnf?.toDouble() ?? 0.0;
    final formattedAmount = NumberFormat('#,###').format(amount);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: ColorManager.lightBlue.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ColorManager.lightBlue.withValues(alpha: 0.5),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            // Afficher les détails de la transaction
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.tv_rounded,
                            color: ColorManager.secondary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              transaction.decoderNumber ?? 'Décodeur inconnu',
                              style: TextStyle(
                                color: ColorManager.darkPrimary,
                                fontSize: FontSize.s14,
                                fontWeight: FontWeightManager.semiBold,
                                fontFamily: FontConstants.fontFamily,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(transaction.status)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _getStatusColor(transaction.status)
                              .withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _getStatusText(transaction.status),
                        style: TextStyle(
                          color: _getStatusColor(transaction.status),
                          fontSize: FontSize.s11,
                          fontWeight: FontWeightManager.semiBold,
                          fontFamily: FontConstants.fontFamily,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Package et durée
                if (transaction.packageId != null ||
                    transaction.durationId != null)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        if (transaction.packageId != null)
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  Icons.subscriptions_rounded,
                                  color: ColorManager.grey,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Package ${transaction.packageId}',
                                  style: TextStyle(
                                    color: ColorManager.darkGrey,
                                    fontSize: FontSize.s13,
                                    fontFamily: FontConstants.fontFamily,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (transaction.durationId != null)
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                color: ColorManager.grey,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Durée: ${transaction.durationId}',
                                style: TextStyle(
                                  color: ColorManager.darkGrey,
                                  fontSize: FontSize.s13,
                                  fontFamily: FontConstants.fontFamily,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                Divider(
                  color: ColorManager.lightGrey,
                  thickness: 0.5,
                ),

                // Montant et date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$formattedAmount GNF',
                          style: TextStyle(
                            color: ColorManager.darkPrimary,
                            fontSize: FontSize.s16,
                            fontWeight: FontWeightManager.bold,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            color: ColorManager.grey,
                            fontSize: FontSize.s11,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                      ],
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: ColorManager.grey,
                      size: 14,
                    ),
                  ],
                ),

                // Référence
                if (transaction.referenceNumber != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Ref: ${transaction.referenceNumber}',
                      style: TextStyle(
                        color: ColorManager.grey,
                        fontSize: FontSize.s11,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Méthode helper pour obtenir le nom du mois
  String _getMonthName(int month) {
    const months = [
      '',
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Juin',
      'Juil',
      'Août',
      'Sep',
      'Oct',
      'Nov',
      'Déc'
    ];
    return months[month];
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'completed':
      case 'réussi':
        return Colors.green;
      case 'pending':
      case 'en cours':
        return ColorManager.secondary;
      case 'failed':
      case 'échec':
        return ColorManager.error;
      default:
        return ColorManager.grey;
    }
  }

  String _getStatusText(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'completed':
        return 'Réussi';
      case 'pending':
        return 'En cours';
      case 'failed':
        return 'Échec';
      case 'réussi':
      case 'en cours':
      case 'échec':
        return status ?? 'Inconnu';
      default:
        return status ?? 'Inconnu';
    }
  }

  Widget _buildBottomButtons() {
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
        child: Row(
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
              child: ElevatedButton(
                onPressed: _isValidDecoder && !_isAddingFavorite
                    ? _handleContinue
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.secondary,
                  disabledBackgroundColor:
                      ColorManager.grey.withValues(alpha: 0.3),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: _isValidDecoder ? 3 : 0,
                  shadowColor: ColorManager.secondary.withValues(alpha: 0.3),
                ),
                child: _isAddingFavorite
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: ColorManager.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Continuer',
                            style: TextStyle(
                              color: ColorManager.white,
                              fontSize: FontSize.s15,
                              fontWeight: FontWeightManager.semiBold,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: ColorManager.white,
                            size: 18,
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleContinue() async {
    if (!_isValidDecoder) return;
    final decoder = _decoderController.text.trim();

    setState(() => _isAddingFavorite = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final decoderInfos = await authProvider.checkDecoderInfos(decoder);

      if (decoderInfos == null) {
        setState(() => _isAddingFavorite = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                "Aucun abonné correspondant trouvé (numéro invalide)"),
            backgroundColor: ColorManager.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
        return;
      }

      // Prépare les infos à afficher dans le dialog
      final infos = [
        if (decoderInfos['nom'] != null)
          {
            'icon': Icons.person_rounded,
            'label': 'Nom',
            'value': decoderInfos['nom']
          },
        if (decoderInfos['offre'] != null)
          {
            'icon': Icons.subscriptions_rounded,
            'label': 'Offre',
            'value': decoderInfos['offre']
          },
        if (decoderInfos['ville'] != null)
          {
            'icon': Icons.location_city_rounded,
            'label': 'Ville',
            'value': decoderInfos['ville']
          },
        if (decoderInfos['adresse'] != null)
          {
            'icon': Icons.home_rounded,
            'label': 'Adresse',
            'value': decoderInfos['adresse']
          },
        if (decoderInfos['date_fin'] != null)
          {
            'icon': Icons.calendar_month_rounded,
            'label': 'Date de fin',
            'value': decoderInfos['date_fin']
          },
        if (decoderInfos['vecteur'] != null)
          {
            'icon': Icons.router_rounded,
            'label': 'Vecteur',
            'value': decoderInfos['vecteur']
          },
      ];

      // Affiche un Dialog pour confirmation avant de continuer
      final continuer = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: ColorManager.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [ColorManager.secondary, ColorManager.mediumBlue],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: ColorManager.white.withValues(alpha: 0.3),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: ColorManager.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  "Décodeur trouvé !",
                  style: TextStyle(
                    color: ColorManager.white,
                    fontWeight: FontWeightManager.bold,
                    fontSize: FontSize.s18,
                  ),
                ),
              ],
            ),
          ),
          titlePadding: EdgeInsets.zero,
          content: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...infos.map((info) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ColorManager.lightBlue.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            info['icon'] as IconData,
                            color: ColorManager.secondary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  info['label'] as String,
                                  style: TextStyle(
                                    color: ColorManager.grey,
                                    fontSize: FontSize.s12,
                                    fontFamily: FontConstants.fontFamily,
                                  ),
                                ),
                                Text(
                                  info['value'] as String,
                                  style: TextStyle(
                                    color: ColorManager.darkPrimary,
                                    fontSize: FontSize.s14,
                                    fontWeight: FontWeightManager.semiBold,
                                    fontFamily: FontConstants.fontFamily,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                "Annuler",
                style: TextStyle(
                  color: ColorManager.grey,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.secondary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                "Continuer",
                style: TextStyle(
                  color: ColorManager.white,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ),
          ],
        ),
      );

      setState(() => _isAddingFavorite = false);

      if (continuer == true) {
        final isFavorite =
            _favoriteDecoders.any((fav) => fav.decoderNumber == decoder);
        if (!isFavorite) {
          _showAddToFavoritesDialog(decoder);
        } else {
          _navigateToSubscriptionSelection(decoder);
        }
      }
    } catch (e) {
      setState(() => _isAddingFavorite = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur lors de la vérification du décodeur: $e"),
          backgroundColor: ColorManager.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showAddToFavoritesDialog(String decoder) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: ColorManager.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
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
                  Icons.favorite_rounded,
                  color: ColorManager.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Ajouter aux favoris',
                style: TextStyle(
                  color: ColorManager.darkPrimary,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ],
          ),
          content: Text(
            'Voulez-vous ajouter ce décodeur à vos favoris pour un accès plus rapide ?',
            style: TextStyle(
              color: ColorManager.darkGrey,
              fontSize: FontSize.s14,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _navigateToSubscriptionSelection(decoder);
              },
              child: Text(
                'Non merci',
                style: TextStyle(
                  color: ColorManager.grey,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await _addToFavorites(decoder);
                _navigateToSubscriptionSelection(decoder);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Ajouter',
                style: TextStyle(
                  color: ColorManager.white,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _navigateToSubscriptionSelection(String decoder) {
    if (decoder.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Numéro de décodeur requis'),
          backgroundColor: ColorManager.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubscriptionSelectionView(
          decoderNumber: decoder,
        ),
      ),
    );
  }

  void _showManageFavoritesDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            bool isDeleting = false;

            return AlertDialog(
              backgroundColor: ColorManager.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          ColorManager.primary,
                          ColorManager.darkPrimary
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      color: ColorManager.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Gérer les favoris',
                    style: TextStyle(
                      color: ColorManager.darkPrimary,
                      fontWeight: FontWeightManager.semiBold,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _favoriteDecoders.length,
                  itemBuilder: (context, index) {
                    final favorite = _favoriteDecoders[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: ColorManager.lightBlue.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ColorManager.lightBlue.withValues(alpha: 0.5),
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: ColorManager.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.tv_rounded,
                            color: ColorManager.secondary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          favorite.decoderNumber,
                          style: TextStyle(
                            color: ColorManager.darkPrimary,
                            fontWeight: FontWeightManager.semiBold,
                          ),
                        ),
                        subtitle: Text(
                          'Ajouté le ${favorite.createdAt?.toString().split(' ')[0] ?? 'N/A'}',
                          style: TextStyle(
                            color: ColorManager.grey,
                            fontSize: FontSize.s12,
                          ),
                        ),
                        trailing: isDeleting
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: ColorManager.secondary,
                                  strokeWidth: 2,
                                ),
                              )
                            : IconButton(
                                icon: Icon(
                                  Icons.delete_rounded,
                                  color: ColorManager.error,
                                ),
                                onPressed: () async {
                                  setDialogState(() {
                                    isDeleting = true;
                                  });

                                  try {
                                    final authProvider =
                                        Provider.of<AuthProvider>(
                                      context,
                                      listen: false,
                                    );

                                    // Appeler l'API pour supprimer le favori
                                    final updatedFavorites = await authProvider
                                        .removeCurrentUserFavoriteDecoder(
                                      favorite.decoderNumber,
                                    );

                                    // Mettre à jour la liste locale
                                    setState(() {
                                      _favoriteDecoders = updatedFavorites;
                                    });

                                    // Fermer le dialog si tous les favoris sont supprimés
                                    if (_favoriteDecoders.isEmpty && mounted) {
                                      Navigator.pop(context);
                                    }

                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: const Text(
                                              'Décodeur supprimé des favoris'),
                                          backgroundColor:
                                              ColorManager.secondary,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content:
                                              Text('Erreur: ${e.toString()}'),
                                          backgroundColor: ColorManager.error,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setDialogState(() {
                                        isDeleting = false;
                                      });
                                    }
                                  }
                                },
                              ),
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Fermer',
                    style: TextStyle(
                      color: ColorManager.secondary,
                      fontWeight: FontWeightManager.medium,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
