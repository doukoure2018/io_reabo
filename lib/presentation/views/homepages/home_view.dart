import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:io_reabo/exceptions/session_expired_exception.dart';
import 'package:io_reabo/models/transactionDto.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/creditpages/credit_histo_view.dart';
import 'package:io_reabo/presentation/views/firstScreen/first_screen.dart';
import 'package:io_reabo/presentation/views/profilpage/widgets/decodeur_input_view.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:io_reabo/presentation/views/transactions/transaction_receipt_view.dart';
import 'package:io_reabo/presentation/views/widgets/session_wrapper.dart';
import 'package:io_reabo/presentation/views/transactions/all_transactions_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/user_provider.dart';
import 'package:io_reabo/service/bio_authentication_service.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeView extends StatefulWidget {
  static const String routeName = '/home';
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final BiometricAuthService _biometricService = BiometricAuthService();

  bool _isBiometricAvailable = false;
  bool _isBiometricEnabled = false;
  bool _isLoadingBiometric = false;

  // Variables pour les transactions
  List<TransactionDto> _transactions = [];
  bool _isLoadingTransactions = true;
  String? _transactionsError;

  bool _isCreditVisible = false;
  bool _isLoadingCreditVisibility = true;

  @override
  void initState() {
    super.initState();
    _initializeBiometricState();
    _loadCreditVisibilityPreference();
    _loadTransactions();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupAuthListener();
    });
  }

  void _setupAuthListener() {
    final authProvider = context.read<AuthProvider>();

    authProvider.addListener(() {
      if (!authProvider.isLogged && mounted) {
        // Si déconnecté, retourner à la page de connexion
        Navigator.pushNamedAndRemoveUntil(
          context,
          FirstScreenView.routeName,
          (route) => false,
        );
      }
    });
  }

  Future<void> _loadCreditVisibilityPreference() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final visibility = await authProvider.storage.read(
        key: 'credit_visibility',
      );

      setState(() {
        // Si c'est la première fois (visibility == null), le crédit est caché
        _isCreditVisible = visibility == 'true';
        _isLoadingCreditVisibility = false;
      });
    } catch (e) {
      setState(() {
        _isCreditVisible = false;
        _isLoadingCreditVisibility = false;
      });
    }
  }

  // Basculer la visibilité et sauvegarder la préférence
  Future<void> _toggleCreditVisibility() async {
    setState(() {
      _isCreditVisible = !_isCreditVisible;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      await authProvider.storage.write(
        key: 'credit_visibility',
        value: _isCreditVisible.toString(),
      );
    } catch (e) {
      print('Erreur sauvegarde préférence visibilité: $e');
    }
  }

  Future<void> _loadTransactions() async {
    try {
      setState(() {
        _isLoadingTransactions = true;
        _transactionsError = null;
      });

      final authProvider = context.read<AuthProvider>();
      final transactions = await authProvider.getAllTransactions();

      if (mounted) {
        setState(() {
          _transactions = transactions;
          _isLoadingTransactions = false;
        });
      }
    } on SessionExpiredException catch (e) {
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          SigninView.routeName,
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _transactionsError = 'Erreur lors du chargement des transactions';
          _isLoadingTransactions = false;
        });
      }
    }
  }

  // Méthode pour formater la date de manière relative
  String _getRelativeDate(DateTime? date) {
    if (date == null) return 'Date inconnue';

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'À l\'instant';
        }
        return 'il y a ${difference.inMinutes} min';
      }
      return 'il y a ${difference.inHours}h';
    } else if (difference.inDays == 1) {
      return 'Hier';
    } else if (difference.inDays < 7) {
      return 'il y a ${difference.inDays} jours';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return 'il y a $weeks semaine${weeks > 1 ? 's' : ''}';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return 'il y a $months mois';
    } else {
      return DateFormat('dd/MM/yyyy').format(date);
    }
  }

  // Méthode pour obtenir l'icône et les couleurs selon le type de transaction
  Map<String, dynamic> _getTransactionDisplay(TransactionDto transaction) {
    // Déterminer le type basé sur le packageId ou d'autres critères
    String type = 'Réabonnement';
    IconData icon = Icons.refresh_rounded;
    List<Color> gradient = [ColorManager.secondary, ColorManager.mediumBlue];

    // Vérifier si c'est une transaction positive ou négative basé sur le montant
    if (transaction.amountGnf != null && transaction.amountGnf! < 0) {
      type = 'Paiement';
      icon = Icons.payment_rounded;
      gradient = [ColorManager.error, Colors.pink];
    }

    // Personnaliser selon le packageId si disponible
    if (transaction.packageId != null) {
      switch (transaction.packageId!.toLowerCase()) {
        case 'access':
          type = 'ACCESS';
          icon = Icons.lock_open_rounded;
          gradient = [Colors.blue, Colors.lightBlue];
          break;
        case 'evasion':
          type = 'ÉVASION';
          icon = Icons.flight_rounded;
          gradient = [Colors.purple, Colors.deepPurple];
          break;
        case 'essentiel':
          type = 'ESSENTIEL';
          icon = Icons.star_rounded;
          gradient = [Colors.orange, Colors.deepOrange];
          break;
        case 'evasion+':
          type = 'ÉVASION+';
          icon = Icons.flight_takeoff_rounded;
          gradient = [Colors.indigo, Colors.deepPurple];
          break;
        case 'tout+':
          type = 'TOUT+';
          icon = Icons.all_inclusive_rounded;
          gradient = [Colors.teal, Colors.cyan];
          break;
        default:
        // Garder les valeurs par défaut
      }
    }

    return {'type': type, 'icon': icon, 'gradient': gradient};
  }

  // Méthode pour obtenir la couleur du statut
  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'effectuée':
      case 'completed':
        return Colors.green;
      case 'pending':
      case 'en cours':
        return Colors.orange;
      case 'failed':
      case 'échouée':
        return ColorManager.error;
      default:
        return ColorManager.grey;
    }
  }

  // Méthode pour obtenir le texte du statut
  String _getStatusText(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'completed':
        return 'Effectuée';
      case 'pending':
        return 'En cours';
      case 'failed':
        return 'Échouée';
      default:
        return status ?? 'Inconnu';
    }
  }

  Future<void> _initializeBiometricState() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final isAvailable = await _biometricService.isBiometricAvailable();
      final isEnabled = await authProvider.isBiometricEnabled();

      if (mounted) {
        setState(() {
          _isBiometricAvailable = isAvailable;
          _isBiometricEnabled = isEnabled;
        });
      }
    } catch (e) {
      print('Erreur lors de l\'initialisation de l\'état biométrique: $e');
    }
  }

  String _getFormattedExpiryDate(Map<String, dynamic>? sessionInfo) {
    if (sessionInfo == null) return 'Non disponible';

    // Essayer d'abord expiryFormatted
    if (sessionInfo['expiryFormatted'] != null &&
        sessionInfo['expiryFormatted'].toString().isNotEmpty) {
      return sessionInfo['expiryFormatted'];
    }

    // Sinon essayer de formater expiry
    if (sessionInfo['expiry'] != null) {
      try {
        DateTime date;
        if (sessionInfo['expiry'] is DateTime) {
          date = sessionInfo['expiry'];
        } else {
          // Peut-être que c'est stocké comme String
          date = DateTime.parse(sessionInfo['expiry'].toString());
        }

        // Format simple mais clair
        final day = date.day.toString().padLeft(2, '0');
        final month = date.month.toString().padLeft(2, '0');
        final year = date.year;
        final hour = date.hour.toString().padLeft(2, '0');
        final minute = date.minute.toString().padLeft(2, '0');

        return '$day/$month/$year à $hour:$minute';
      } catch (e) {
        print('Erreur formatage date expiry: $e');
      }
    }

    // Si on a daysRemaining, calculer approximativement
    if (sessionInfo['daysRemaining'] != null) {
      final days = sessionInfo['daysRemaining'];
      final approximateDate = DateTime.now().add(Duration(days: days));
      final day = approximateDate.day.toString().padLeft(2, '0');
      final month = approximateDate.month.toString().padLeft(2, '0');
      final year = approximateDate.year;

      return '≈ $day/$month/$year';
    }

    return 'Non disponible';
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_isLoadingBiometric || !_isBiometricAvailable) return;

    setState(() {
      _isLoadingBiometric = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();

      if (value) {
        final contact = await authProvider.storage.read(key: 'phone') ??
            await authProvider.storage.read(key: 'contact');

        if (contact == null) {
          _showErrorMessage(
            'Impossible de récupérer vos informations de contact',
          );
          return;
        }

        final success = await _biometricService.enableBiometricAuth(contact);

        if (success) {
          setState(() {
            _isBiometricEnabled = true;
          });
          _showSuccessMessage('Authentification biométrique activée');
          HapticFeedback.heavyImpact();
        } else {
          _showErrorMessage(
            'Échec de l\'activation de l\'authentification biométrique',
          );
        }
      } else {
        await _biometricService.disableBiometricAuth();
        setState(() {
          _isBiometricEnabled = false;
        });
        _showSuccessMessage('Authentification biométrique désactivée');
        HapticFeedback.mediumImpact();
      }
    } catch (e) {
      print('Erreur lors du changement d\'état biométrique: $e');
      _showErrorMessage('Une erreur s\'est produite');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingBiometric = false;
        });
      }
    }
  }

  void _showTransactionReceipt(TransactionDto transaction) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) =>
            TransactionReceiptView(transaction: transaction),
      ),
    );
  }

  // Alternative: Navigation complète vers une nouvelle page
  void _showTransactionReceiptFullScreen(TransactionDto transaction) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransactionReceiptView(transaction: transaction),
      ),
    );
  }

  void _showSimpleTransactionReceipt(TransactionDto transaction) {
    final displayInfo = _getTransactionDisplay(transaction);
    final amount = transaction.amountGnf ?? 0;
    final isPositive = amount >= 0;
    final formattedAmount = NumberFormat('#,##0', 'fr_FR').format(amount.abs());
    final dateStr = transaction.transactionDate != null
        ? DateFormat('dd/MM/yyyy à HH:mm').format(transaction.transactionDate!)
        : 'Date inconnue';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            // Barre de fermeture
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: ColorManager.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // En-tête
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Reçu de transaction',
                    style: TextStyle(
                      fontSize: FontSize.s20,
                      fontWeight: FontWeightManager.bold,
                      color: ColorManager.darkPrimary,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.share_rounded,
                      color: ColorManager.primary,
                    ),
                    onPressed: () async {
                      // Partage simple du texte
                      final message = '''
Reçu IO REABO

${displayInfo['type']}
Montant: ${isPositive ? '+' : '-'}$formattedAmount GNF
Date: $dateStr
Statut: ${_getStatusText(transaction.status)}
${transaction.decoderNumber != null ? 'Décodeur: ${transaction.decoderNumber}' : ''}

Merci d'utiliser IO REABO!
''';

                      await Share.share(
                        message,
                        subject: 'Reçu de transaction IO REABO',
                      );
                    },
                  ),
                ],
              ),
            ),

            // Corps du reçu
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    // Logo et type
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: displayInfo['gradient'] as List<Color>,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        displayInfo['icon'] as IconData,
                        color: ColorManager.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      displayInfo['type'] as String,
                      style: TextStyle(
                        fontSize: FontSize.s18,
                        fontWeight: FontWeightManager.semiBold,
                        color: ColorManager.darkPrimary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Montant
                    Text(
                      '${isPositive ? '+' : '-'}$formattedAmount',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeightManager.bold,
                        color: isPositive
                            ? Colors.green.shade600
                            : ColorManager.error,
                      ),
                    ),
                    Text(
                      'GNF',
                      style: TextStyle(
                        fontSize: FontSize.s16,
                        color: ColorManager.darkGrey,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Détails
                    _buildSimpleDetailRow('Date', dateStr),
                    _buildSimpleDetailRow(
                      'Statut',
                      _getStatusText(transaction.status),
                    ),
                    if (transaction.id != null)
                      _buildSimpleDetailRow(
                        'ID Transaction',
                        transaction.id! as String,
                      ),
                    if (transaction.decoderNumber != null)
                      _buildSimpleDetailRow(
                        'Décodeur',
                        transaction.decoderNumber!,
                      ),

                    const SizedBox(height: 32),

                    // Boutons d'action
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final message = '''
Reçu IO REABO

${displayInfo['type']}
Montant: ${isPositive ? '+' : '-'}$formattedAmount GNF
Date: $dateStr
Statut: ${_getStatusText(transaction.status)}
${transaction.decoderNumber != null ? 'Décodeur: ${transaction.decoderNumber}' : ''}

Merci d'utiliser IO REABO!
''';

                              // Partager sur WhatsApp
                              final whatsappUrl =
                                  'whatsapp://send?text=${Uri.encodeComponent(message)}';
                              if (await canLaunch(whatsappUrl)) {
                                await launch(whatsappUrl);
                              } else {
                                // Fallback
                                Share.share(message);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF25D366),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(
                              Icons.chat,
                              color: Colors.white,
                              size: 20,
                            ),
                            label: Text(
                              'WhatsApp',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: FontSize.s14,
                                fontWeight: FontWeightManager.semiBold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ColorManager.lightGrey,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: Icon(
                              Icons.close_rounded,
                              color: ColorManager.darkPrimary,
                              size: 20,
                            ),
                            label: Text(
                              'Fermer',
                              style: TextStyle(
                                color: ColorManager.darkPrimary,
                                fontSize: FontSize.s14,
                                fontWeight: FontWeightManager.semiBold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleDetailRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: ColorManager.lightBlue.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: ColorManager.grey, fontSize: FontSize.s14),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s14,
                fontWeight: FontWeightManager.semiBold,
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: FontConstants.fontFamily,
            color: ColorManager.white,
          ),
        ),
        backgroundColor: ColorManager.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: FontConstants.fontFamily,
            color: ColorManager.white,
          ),
        ),
        backgroundColor: ColorManager.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // Correction de la méthode build dans HomeView :

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        // Si pas connecté, afficher un indicateur de chargement
        if (!authProvider.isLogged) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Si connecté, afficher la page normale
        return SessionWrapper(
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: ColorManager.lightBlue,
            drawer: _buildDrawer(),
            body: RefreshIndicator(
              onRefresh: _loadTransactions,
              color: ColorManager.primary,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildWalletHeader()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                      child: _buildServicesSection(),
                    ),
                  ),
                  SliverToBoxAdapter(child: _buildTransactionsSection()),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWalletHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ColorManager.primary, ColorManager.darkPrimary],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: ColorManager.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top bar avec menu et notifications
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: ColorManager.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.menu_rounded,
                        color: ColorManager.white,
                        size: 24,
                      ),
                      onPressed: () {
                        _scaffoldKey.currentState?.openDrawer();
                      },
                    ),
                  ),
                  // Mon Crédit Disponible
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: ColorManager.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: InkWell(
                      onTap: _toggleCreditVisibility,
                      borderRadius: BorderRadius.circular(20),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_rounded,
                            color: ColorManager.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Mon Crédit',
                            style: TextStyle(
                              color: ColorManager.white,
                              fontSize: FontSize.s12,
                              fontWeight: FontWeightManager.medium,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            _isCreditVisible
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            color: ColorManager.white,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: ColorManager.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.notifications_rounded,
                        color: ColorManager.white,
                        size: 22,
                      ),
                      onPressed: () {
                        // Action notifications
                      },
                    ),
                  ),
                ],
              ),
            ),
            // Solde uniquement
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
              child: Column(
                children: [
                  // Affichage du solde
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, child) {
                      return StreamBuilder<Map<String, dynamic>>(
                        stream: authProvider.creditStream,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return FutureBuilder<Map<String, dynamic>>(
                              future: authProvider.getCurrentUserCredit(),
                              builder: (context, futureSnapshot) {
                                if (futureSnapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return SizedBox(
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      color: ColorManager.white,
                                      strokeWidth: 2,
                                    ),
                                  );
                                }

                                final creditData = futureSnapshot.data ?? {};
                                final amount = creditData['amount'] ?? 0.0;
                                final formattedAmount = NumberFormat(
                                  '#,##0.00',
                                  'fr_FR',
                                ).format(amount);

                                return _buildCreditDisplay(formattedAmount);
                              },
                            );
                          }

                          final creditData = snapshot.data ?? {};
                          final amount = creditData['amount'] ?? 0.0;
                          final formattedAmount = NumberFormat(
                            '#,##0.00',
                            'fr_FR',
                          ).format(amount);

                          return _buildCreditDisplay(formattedAmount);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  // Lien vers l'historique des crédits
                  InkWell(
                    onTap: () {
                      _navigateToCreditHistory();
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            ColorManager.secondary.withValues(alpha: 0.3),
                            ColorManager.mediumBlue.withValues(alpha: 0.3),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: ColorManager.white.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            color: ColorManager.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Historique des crédits',
                            style: TextStyle(
                              color: ColorManager.white,
                              fontSize: FontSize.s12,
                              fontWeight: FontWeightManager.medium,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: ColorManager.white,
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Section Changer d'abonnement dans le header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: _buildMainServiceInHeader(),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToCreditHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreditHistoryView()),
    );
  }

  Widget _buildCreditDisplay(String formattedAmount) {
    return GestureDetector(
      onTap: _toggleCreditVisibility,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'GNF ',
            style: TextStyle(
              color: ColorManager.white.withValues(alpha: 0.9),
              fontSize: FontSize.s18,
              fontWeight: FontWeightManager.medium,
              fontFamily: FontConstants.fontFamily,
            ),
          ),
          AnimatedCrossFade(
            firstChild: Text(
              formattedAmount,
              style: TextStyle(
                color: ColorManager.white,
                fontSize: 28,
                fontWeight: FontWeightManager.bold,
                fontFamily: FontConstants.fontFamily,
                letterSpacing: -0.5,
              ),
            ),
            secondChild: Row(
              children: [
                Text(
                  '••••••',
                  style: TextStyle(
                    color: ColorManager.white,
                    fontSize: 28,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.visibility_off_rounded,
                  color: ColorManager.white.withValues(alpha: 0.7),
                  size: 18,
                ),
              ],
            ),
            crossFadeState: _isCreditVisible
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }

  Widget _buildMainServiceInHeader() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const DecoderInputView()),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [ColorManager.secondary, ColorManager.mediumBlue],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: ColorManager.secondary.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ColorManager.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.swap_horizontal_circle_rounded,
                  color: ColorManager.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Changer d\'abonnement',
                      style: TextStyle(
                        color: ColorManager.white,
                        fontSize: FontSize.s15,
                        fontWeight: FontWeightManager.bold,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Modifier votre forfait facilement',
                      style: TextStyle(
                        color: ColorManager.white.withValues(alpha: 0.9),
                        fontSize: FontSize.s12,
                        fontWeight: FontWeightManager.regular,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: ColorManager.white,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Services rapides',
          style: TextStyle(
            color: ColorManager.darkPrimary,
            fontSize: FontSize.s18,
            fontWeight: FontWeightManager.bold,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildServiceItem(
                icon: Icons.add_shopping_cart_rounded,
                label: 'Commande Kits',
                gradient: [ColorManager.secondary, ColorManager.mediumBlue],
                onTap: () {
                  print('Commande Kits');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildServiceItem(
                icon: Icons.location_on_rounded,
                label: 'Localiser Prestataire',
                gradient: [ColorManager.primary, ColorManager.darkPrimary],
                onTap: () {
                  print('Localiser un Prestataire');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildServiceItem(
                icon: Icons.group_add_rounded,
                label: 'Recrutement',
                gradient: [ColorManager.mediumBlue, ColorManager.secondary],
                onTap: () {
                  print('Recrutement');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildServiceItem(
                icon: Icons.more_horiz_rounded,
                label: 'Plus',
                gradient: [ColorManager.grey, ColorManager.darkGrey],
                onTap: () {
                  print('Voir plus de services');
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildServiceItem({
    required IconData icon,
    required String label,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: ColorManager.white, size: 22),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 32,
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: ColorManager.darkGrey,
                    fontSize: FontSize.s11,
                    fontWeight: FontWeightManager.medium,
                    fontFamily: FontConstants.fontFamily,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsSection() {
    return Container(
      constraints: BoxConstraints(
        minHeight: MediaQuery.of(context).size.height * 0.4,
      ),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: ColorManager.primary.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Transactions récentes',
                  style: TextStyle(
                    color: ColorManager.darkPrimary,
                    fontSize: FontSize.s18,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Naviguer vers toutes les transactions
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            AllTransactionsView(allTransactions: _transactions),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
                  child: Text(
                    'Voir tout',
                    style: TextStyle(
                      color: ColorManager.secondary,
                      fontSize: FontSize.s13,
                      fontWeight: FontWeightManager.semiBold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(child: _buildTransactionsList()),
        ],
      ),
    );
  }

  Widget _buildTransactionsList() {
    if (_isLoadingTransactions) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: CircularProgressIndicator(color: ColorManager.primary),
        ),
      );
    }

    if (_transactionsError != null) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: ColorManager.error,
                size: 48,
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  _transactionsError!,
                  style: TextStyle(
                    color: ColorManager.darkGrey,
                    fontSize: FontSize.s14,
                    fontFamily: FontConstants.fontFamily,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _loadTransactions,
                child: Text(
                  'Réessayer',
                  style: TextStyle(
                    color: ColorManager.primary,
                    fontWeight: FontWeightManager.semiBold,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_transactions.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_rounded,
                color: ColorManager.grey.withValues(alpha: 0.5),
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                'Aucune transaction',
                style: TextStyle(
                  color: ColorManager.darkGrey,
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.semiBold,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Vos transactions apparaîtront ici',
                style: TextStyle(
                  color: ColorManager.grey,
                  fontSize: FontSize.s14,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Prendre les 10 premières transactions
    final recentTransactions = _transactions.take(10).toList();

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: recentTransactions.length,
      itemBuilder: (context, index) {
        return _buildTransactionItem(recentTransactions[index]);
      },
    );
  }

  Widget _buildTransactionItem(TransactionDto transaction) {
    final displayInfo = _getTransactionDisplay(transaction);
    final amount = transaction.amountGnf ?? 0;
    final isPositive = amount >= 0;

    return InkWell(
      onTap: () {
        // Préparer le message du reçu
        final formattedAmount =
            NumberFormat('#,##0', 'fr_FR').format(amount.abs());
        final dateStr = transaction.transactionDate != null
            ? DateFormat('dd/MM/yyyy à HH:mm')
                .format(transaction.transactionDate!)
            : 'Date inconnue';

        final message = '''
🧾 REÇU IO REABO

💰 Montant: ${isPositive ? '+' : '-'}$formattedAmount GNF
📦 Type: ${displayInfo['type']}
📅 Date: $dateStr
✅ Statut: ${_getStatusText(transaction.status)}
${transaction.decoderNumber != null ? '📡 Décodeur: ${transaction.decoderNumber}' : ''}

Merci d'utiliser IO REABO! 🙏
''';
        // Afficher les options de partage
        showModalBottomSheet(
          context: context,
          builder: (context) => Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Partager le reçu',
                  style: TextStyle(
                    fontSize: FontSize.s18,
                    fontWeight: FontWeightManager.bold,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Share.share(message, subject: 'Reçu IO REABO');
                  },
                  icon: const Icon(Icons.share),
                  label: const Text('Partager'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: ColorManager.lightGrey.withValues(alpha: 0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: ColorManager.grey.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: displayInfo['gradient'] as List<Color>,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                displayInfo['icon'] as IconData,
                color: ColorManager.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          displayInfo['type'] as String,
                          style: TextStyle(
                            color: ColorManager.darkPrimary,
                            fontSize: FontSize.s14,
                            fontWeight: FontWeightManager.semiBold,
                            fontFamily: FontConstants.fontFamily,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (transaction.decoderNumber != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color:
                                ColorManager.lightBlue.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            transaction.decoderNumber!,
                            style: TextStyle(
                              color: ColorManager.darkPrimary,
                              fontSize: FontSize.s10,
                              fontWeight: FontWeightManager.medium,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _getRelativeDate(transaction.transactionDate),
                    style: TextStyle(
                      color: ColorManager.grey,
                      fontSize: FontSize.s12,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isPositive ? '+' : ''}${NumberFormat('#,##0', 'fr_FR').format(amount)} GNF',
                  style: TextStyle(
                    color:
                        isPositive ? Colors.green.shade600 : ColorManager.error,
                    fontSize: FontSize.s14,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getStatusColor(transaction.status)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _getStatusText(transaction.status),
                    style: TextStyle(
                      color: _getStatusColor(transaction.status),
                      fontSize: FontSize.s10,
                      fontWeight: FontWeightManager.semiBold,
                      fontFamily: FontConstants.fontFamily,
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

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: ColorManager.white,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 20,
              20,
              20,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [ColorManager.primary, ColorManager.darkPrimary],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [ColorManager.secondary, ColorManager.mediumBlue],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: ColorManager.secondary.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    color: ColorManager.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Consumer<UserProvider>(
                    builder: (context, userProvider, child) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userProvider.fullName.isEmpty
                                ? 'Mon compte'
                                : userProvider.fullName,
                            style: TextStyle(
                              color: ColorManager.white,
                              fontSize: FontSize.s18,
                              fontWeight: FontWeightManager.bold,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mon compte',
                            style: TextStyle(
                              color: ColorManager.white.withValues(alpha: 0.8),
                              fontSize: FontSize.s14,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: ColorManager.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: ColorManager.white,
                      size: 24,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),

          // Liste des options
          Expanded(
            child: Container(
              color: ColorManager.lightBlue.withValues(alpha: 0.3),
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  // Session Mobile avec indicateur
                  _buildSessionMobileItem(),
                  // Biométrie avec switch
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ColorManager.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: ColorManager.grey.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: ColorManager.secondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.fingerprint_rounded,
                          color: ColorManager.secondary,
                          size: 24,
                        ),
                      ),
                      title: Text(
                        'Biométrie',
                        style: TextStyle(
                          color: ColorManager.darkPrimary,
                          fontSize: FontSize.s16,
                          fontWeight: FontWeightManager.medium,
                          fontFamily: FontConstants.fontFamily,
                        ),
                      ),
                      trailing: _isLoadingBiometric
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  ColorManager.secondary,
                                ),
                              ),
                            )
                          : Switch(
                              value:
                                  _isBiometricEnabled && _isBiometricAvailable,
                              onChanged: _isBiometricAvailable
                                  ? _toggleBiometric
                                  : null,
                              activeColor: ColorManager.secondary,
                              activeTrackColor: ColorManager.mediumBlue
                                  .withValues(alpha: 0.5),
                              inactiveThumbColor: ColorManager.grey,
                              inactiveTrackColor: ColorManager.grey.withValues(
                                alpha: 0.3,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  _buildDrawerItem(
                    icon: Icons.headset_mic_rounded,
                    title: 'Nous contacter',
                    iconColor: ColorManager.primary,
                  ),
                  _buildDrawerItem(
                    icon: Icons.share_rounded,
                    title: 'Partager le lien',
                    iconColor: ColorManager.secondary,
                  ),
                  _buildDrawerItem(
                    icon: Icons.dashboard_rounded,
                    title: 'Seuils',
                    iconColor: ColorManager.mediumBlue,
                  ),
                  _buildDrawerItem(
                    icon: Icons.manage_accounts_rounded,
                    title: 'Gérer mon compte',
                    iconColor: ColorManager.darkPrimary,
                  ),

                  // Séparateur
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 20,
                    ),
                    color: ColorManager.grey.withValues(alpha: 0.2),
                  ),

                  _buildDrawerItem(
                    icon: Icons.help_outline_rounded,
                    title: 'Retrouvez-nous',
                    iconColor: ColorManager.primary,
                  ),
                  _buildDrawerItem(
                    icon: Icons.info_outline_rounded,
                    title: 'À Propos',
                    iconColor: ColorManager.secondary,
                  ),
                  _buildDrawerItem(
                    icon: Icons.location_city_rounded,
                    title: 'Nos agences',
                    iconColor: ColorManager.mediumBlue,
                  ),
                  _buildDrawerItem(
                    icon: Icons.support_agent_rounded,
                    title: 'Discuter avec un conseiller',
                    iconColor: ColorManager.darkPrimary,
                  ),
                ],
              ),
            ),
          ),

          // Bouton déconnexion en bas
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ColorManager.white,
              boxShadow: [
                BoxShadow(
                  color: ColorManager.grey.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _showLogoutConfirmation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.error,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      color: ColorManager.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Déconnexion',
                      style: TextStyle(
                        color: ColorManager.white,
                        fontSize: FontSize.s16,
                        fontWeight: FontWeightManager.semiBold,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour afficher l'état de la session mobile dans le drawer
  Widget _buildSessionMobileItem() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return FutureBuilder<Map<String, dynamic>?>(
          future: authProvider.getMobileSessionInfo(),
          builder: (context, snapshot) {
            bool hasSession = snapshot.hasData && snapshot.data != null;
            Map<String, dynamic>? sessionInfo = snapshot.data;

            Color statusColor = ColorManager.grey;
            String statusText = 'Inactive';
            String? subtitle;
            List<Color> gradientColors = [
              ColorManager.grey,
              ColorManager.darkGrey,
            ];

            if (hasSession && sessionInfo!['active'] == true) {
              int daysRemaining = sessionInfo['daysRemaining'] ?? 0;
              if (sessionInfo['expiringSoon'] == true) {
                statusColor = Colors.orange;
                statusText = 'Expire bientôt';
                gradientColors = [Colors.orange, Colors.deepOrange];
              } else {
                statusColor = ColorManager.secondary;
                statusText = 'Active';
                gradientColors = [
                  ColorManager.secondary,
                  ColorManager.mediumBlue,
                ];
              }
              subtitle = '$daysRemaining jours restants';
            }

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: ColorManager.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: ColorManager.grey.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: gradientColors),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Stack(
                    children: [
                      Icon(
                        Icons.phone_android_rounded,
                        color: ColorManager.white,
                        size: 24,
                      ),
                      if (hasSession)
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: ColorManager.white,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                title: Text(
                  'Session Mobile',
                  style: TextStyle(
                    color: ColorManager.darkPrimary,
                    fontSize: FontSize.s16,
                    fontWeight: FontWeightManager.medium,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
                subtitle: subtitle != null
                    ? Text(
                        subtitle,
                        style: TextStyle(
                          color: ColorManager.grey,
                          fontSize: FontSize.s12,
                          fontFamily: FontConstants.fontFamily,
                        ),
                      )
                    : null,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradientColors
                          .map((c) => c.withValues(alpha: 0.1))
                          .toList(),
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: FontSize.s12,
                      fontWeight: FontWeightManager.semiBold,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                ),
                onTap: () => _showSessionDetailsDialog(),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required Color iconColor,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: ColorManager.grey.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: ColorManager.darkPrimary,
            fontSize: FontSize.s15,
            fontWeight: FontWeightManager.medium,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          color: ColorManager.grey,
          size: 16,
        ),
        onTap: onTap ??
            () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '$title - Fonctionnalité à venir',
                    style: TextStyle(fontFamily: FontConstants.fontFamily),
                  ),
                  backgroundColor: ColorManager.primary,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              );
            },
      ),
    );
  }

  void _showLogoutConfirmation() {
    Navigator.pop(context);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ColorManager.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: ColorManager.error,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Déconnexion',
                style: TextStyle(
                  color: ColorManager.darkPrimary,
                  fontSize: FontSize.s18,
                  fontWeight: FontWeightManager.bold,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ],
          ),
          content: Text(
            'Êtes-vous sûr de vouloir vous déconnecter ?',
            style: TextStyle(
              color: ColorManager.darkGrey,
              fontSize: FontSize.s15,
              fontFamily: FontConstants.fontFamily,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Annuler',
                style: TextStyle(
                  color: ColorManager.grey,
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  Navigator.pop(context);

                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (BuildContext context) {
                      return Center(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: ColorManager.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: ColorManager.black.withValues(
                                  alpha: 0.1,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  ColorManager.primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Déconnexion en cours',
                                style: TextStyle(
                                  color: ColorManager.darkPrimary,
                                  fontSize: FontSize.s15,
                                  fontWeight: FontWeightManager.medium,
                                  fontFamily: FontConstants.fontFamily,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );

                  final authProvider = Provider.of<AuthProvider>(
                    context,
                    listen: false,
                  );
                  await authProvider.signout();

                  if (mounted) {
                    Navigator.pop(context);
                  }

                  print('🚪 Utilisateur déconnecté avec succès');

                  if (mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      SigninView.routeName,
                      (route) => false,
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context);
                  }

                  print('❌ Erreur lors de la déconnexion: $e');

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text(
                          'Erreur lors de la déconnexion. Veuillez réessayer.',
                          style: TextStyle(
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                        backgroundColor: ColorManager.error,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.error,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Déconnecter',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Dialogue pour afficher les détails de la session
  Future<void> _showSessionDetailsDialog() async {
    Navigator.pop(context); // Fermer le drawer d'abord

    final authProvider = context.read<AuthProvider>();
    final sessionInfo = await authProvider.getMobileSessionInfo();

    if (!mounted) return;

    if (sessionInfo == null || sessionInfo['active'] != true) {
      // Pas de session active
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ColorManager.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.phone_disabled_rounded,
                  color: ColorManager.error,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Session Inactive',
                style: TextStyle(
                  color: ColorManager.darkPrimary,
                  fontSize: FontSize.s18,
                  fontWeight: FontWeightManager.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: ColorManager.secondary,
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                'Aucune session mobile active',
                style: TextStyle(
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.bold,
                  color: ColorManager.darkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Connectez-vous avec vérification SMS pour créer une nouvelle session mobile valide 10 jours.',
                style: TextStyle(
                  fontSize: FontSize.s14,
                  color: ColorManager.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'OK',
                style: TextStyle(
                  color: ColorManager.primary,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ),
          ],
        ),
      );
      return;
    }

    // Session active - Afficher les détails
    final bool expiringSoon = sessionInfo['expiringSoon'] ?? false;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: expiringSoon
                      ? [Colors.orange, Colors.deepOrange]
                      : [ColorManager.secondary, ColorManager.mediumBlue],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.security_rounded,
                color: ColorManager.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                expiringSoon
                    ? 'Session Expire Bientôt'
                    : 'Session Mobile Active',
                style: TextStyle(
                  fontSize: FontSize.s18,
                  fontWeight: FontWeightManager.bold,
                  color: ColorManager.darkPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (expiringSoon)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.orange.withValues(alpha: 0.1),
                      Colors.deepOrange.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_rounded,
                      color: Colors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Votre session expire bientôt. Reconnectez-vous pour la renouveler.',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: FontSize.s13,
                          fontWeight: FontWeightManager.medium,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // État
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              margin: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: ColorManager.lightBlue.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'État',
                    style: TextStyle(
                      color: ColorManager.darkGrey,
                      fontSize: FontSize.s14,
                      fontWeight: FontWeightManager.medium,
                    ),
                  ),
                  const Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: Colors.green,
                        size: 16,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Active',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: FontSize.s14,
                          fontWeight: FontWeightManager.semiBold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Date d'expiration
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              margin: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: ColorManager.lightBlue.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Expire le',
                    style: TextStyle(
                      color: ColorManager.darkGrey,
                      fontSize: FontSize.s14,
                      fontWeight: FontWeightManager.medium,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _getFormattedExpiryDate(sessionInfo),
                      style: TextStyle(
                        color: ColorManager.darkPrimary,
                        fontSize: FontSize.s14,
                        fontWeight: FontWeightManager.semiBold,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ),

            // Temps restant
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              margin: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: ColorManager.lightBlue.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Temps restant',
                    style: TextStyle(
                      color: ColorManager.darkGrey,
                      fontSize: FontSize.s14,
                      fontWeight: FontWeightManager.medium,
                    ),
                  ),
                  Text(
                    '${sessionInfo['daysRemaining'] ?? 0} jours',
                    style: TextStyle(
                      color: expiringSoon
                          ? Colors.orange
                          : ColorManager.darkPrimary,
                      fontSize: FontSize.s14,
                      fontWeight: FontWeightManager.semiBold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section avantages
            Container(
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
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: ColorManager.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Avantages de la session',
                        style: TextStyle(
                          fontWeight: FontWeightManager.semiBold,
                          color: ColorManager.darkPrimary,
                          fontSize: FontSize.s15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '• Connexion rapide sans SMS\n'
                    '• Sécurité renforcée\n'
                    '• Notification avant expiration',
                    style: TextStyle(
                      fontSize: FontSize.s13,
                      color: ColorManager.darkGrey,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            ),
            child: Text(
              'Fermer',
              style: TextStyle(
                color: ColorManager.primary,
                fontWeight: FontWeightManager.semiBold,
                fontSize: FontSize.s15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
