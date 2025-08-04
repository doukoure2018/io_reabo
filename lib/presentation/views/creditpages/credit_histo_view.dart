import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:io_reabo/models/SoldeCreditsDto.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class CreditHistoryView extends StatefulWidget {
  static const String routeName = '/credit-history';
  const CreditHistoryView({super.key});

  @override
  State<CreditHistoryView> createState() => _CreditHistoryViewState();
}

class _CreditHistoryViewState extends State<CreditHistoryView> {
  List<SoldeCreditsDto> _creditHistory = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCreditHistory();
  }

  Future<void> _loadCreditHistory() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final authProvider = context.read<AuthProvider>();
      final history = await authProvider.getCreditHistory();

      if (mounted) {
        setState(() {
          _creditHistory = history;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Erreur lors du chargement de l\'historique';
          _isLoading = false;
        });
      }
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Date inconnue';

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes < 5) {
          return 'À l\'instant';
        }
        return 'Il y a ${difference.inMinutes} min';
      }
      return 'Aujourd\'hui à ${DateFormat('HH:mm').format(date)}';
    } else if (difference.inDays == 1) {
      return 'Hier à ${DateFormat('HH:mm').format(date)}';
    } else if (difference.inDays < 7) {
      return DateFormat('EEEE à HH:mm', 'fr_FR').format(date);
    } else {
      return DateFormat('dd/MM/yyyy à HH:mm').format(date);
    }
  }

  Color _getAmountColor(double amount, double? lastAmount) {
    if (lastAmount == null) return ColorManager.darkPrimary;
    if (amount > lastAmount) return Colors.green;
    if (amount < lastAmount) return ColorManager.error;
    return ColorManager.darkPrimary;
  }

  IconData _getTransactionIcon(double amount, double? lastAmount) {
    if (lastAmount == null) return Icons.account_balance_wallet_rounded;
    if (amount > lastAmount) return Icons.arrow_upward_rounded;
    if (amount < lastAmount) return Icons.arrow_downward_rounded;
    return Icons.horizontal_rule_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightBlue,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: ColorManager.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: ColorManager.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Historique des crédits',
                  style: TextStyle(
                    color: ColorManager.white,
                    fontSize: FontSize.s20,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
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
                    Icons.refresh_rounded,
                    color: ColorManager.white,
                  ),
                  onPressed: _loadCreditHistory,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildCurrentBalance(),
        ],
      ),
    );
  }

  Widget _buildCurrentBalance() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return FutureBuilder<Map<String, dynamic>>(
          future: authProvider.getCurrentUserCredit(),
          builder: (context, snapshot) {
            final creditData = snapshot.data ?? {};
            final amount = creditData['amount'] ?? 0.0;
            final formattedAmount =
                NumberFormat('#,##0.00', 'fr_FR').format(amount);

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ColorManager.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ColorManager.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ColorManager.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: ColorManager.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Solde actuel',
                          style: TextStyle(
                            color: ColorManager.white.withValues(alpha: 0.8),
                            fontSize: FontSize.s14,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'GNF $formattedAmount',
                          style: TextStyle(
                            color: ColorManager.white,
                            fontSize: FontSize.s18,
                            fontWeight: FontWeightManager.bold,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: ColorManager.primary,
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: ColorManager.error,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(
                color: ColorManager.darkGrey,
                fontSize: FontSize.s16,
                fontFamily: FontConstants.fontFamily,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadCreditHistory,
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Réessayer',
                style: TextStyle(
                  color: ColorManager.white,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_creditHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history_rounded,
              color: ColorManager.grey.withValues(alpha: 0.5),
              size: 80,
            ),
            const SizedBox(height: 16),
            Text(
              'Aucun historique',
              style: TextStyle(
                color: ColorManager.darkGrey,
                fontSize: FontSize.s18,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Votre historique de crédits apparaîtra ici',
              style: TextStyle(
                color: ColorManager.grey,
                fontSize: FontSize.s14,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCreditHistory,
      color: ColorManager.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _creditHistory.length,
        itemBuilder: (context, index) {
          return _buildCreditItem(_creditHistory[index], index);
        },
      ),
    );
  }

  Widget _buildCreditItem(SoldeCreditsDto credit, int index) {
    final difference =
        credit.lastAmount != null ? credit.amount - credit.lastAmount! : 0.0;
    final isPositive = difference >= 0;
    final color = _getAmountColor(credit.amount, credit.lastAmount);
    final icon = _getTransactionIcon(credit.amount, credit.lastAmount);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showCreditDetails(credit),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isPositive
                          ? [Colors.green, Colors.green.shade700]
                          : [ColorManager.error, Colors.red.shade700],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: ColorManager.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mise à jour du solde',
                        style: TextStyle(
                          color: ColorManager.darkPrimary,
                          fontSize: FontSize.s15,
                          fontWeight: FontWeightManager.semiBold,
                          fontFamily: FontConstants.fontFamily,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(credit.createdAt),
                        style: TextStyle(
                          color: ColorManager.grey,
                          fontSize: FontSize.s13,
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
                      NumberFormat('#,##0', 'fr_FR').format(credit.amount),
                      style: TextStyle(
                        color: ColorManager.darkPrimary,
                        fontSize: FontSize.s16,
                        fontWeight: FontWeightManager.bold,
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                    if (credit.lastAmount != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            isPositive
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            color: color,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${isPositive ? '+' : ''}${NumberFormat('#,##0', 'fr_FR').format(difference)}',
                            style: TextStyle(
                              color: color,
                              fontSize: FontSize.s12,
                              fontWeight: FontWeightManager.semiBold,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCreditDetails(SoldeCreditsDto credit) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 4,
                decoration: BoxDecoration(
                  color: ColorManager.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Détails de la transaction',
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s18,
                fontWeight: FontWeightManager.bold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
            const SizedBox(height: 24),
            _buildDetailRow(
              'Montant actuel',
              'GNF ${NumberFormat('#,##0.00', 'fr_FR').format(credit.amount)}',
              ColorManager.darkPrimary,
            ),
            if (credit.lastAmount != null) ...[
              const SizedBox(height: 16),
              _buildDetailRow(
                'Montant précédent',
                'GNF ${NumberFormat('#,##0.00', 'fr_FR').format(credit.lastAmount!)}',
                ColorManager.grey,
              ),
              const SizedBox(height: 16),
              _buildDetailRow(
                'Variation',
                '${credit.amount >= credit.lastAmount! ? '+' : ''}${NumberFormat('#,##0.00', 'fr_FR').format(credit.amount - credit.lastAmount!)} GNF',
                credit.amount >= credit.lastAmount!
                    ? Colors.green
                    : ColorManager.error,
              ),
            ],
            const SizedBox(height: 16),
            _buildDetailRow(
              'Date',
              credit.createdAt != null
                  ? DateFormat('dd MMMM yyyy à HH:mm', 'fr_FR')
                      .format(credit.createdAt!)
                  : 'Date inconnue',
              ColorManager.darkGrey,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Fermer',
                  style: TextStyle(
                    color: ColorManager.white,
                    fontSize: FontSize.s16,
                    fontWeight: FontWeightManager.semiBold,
                  ),
                ),
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: ColorManager.grey,
            fontSize: FontSize.s14,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: FontSize.s15,
            fontWeight: FontWeightManager.semiBold,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
      ],
    );
  }
}
