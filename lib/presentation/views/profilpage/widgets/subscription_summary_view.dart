import 'package:flutter/material.dart';
import 'package:io_reabo/models/subscription_models.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/utils/formatter.dart';
import 'package:provider/provider.dart';

class SubscriptionSummaryView extends StatelessWidget {
  final SubscriptionSelection selection;
  final String? decoderNumber;

  const SubscriptionSummaryView({
    super.key,
    required this.selection,
    this.decoderNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightBlue,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildSummaryCard(),
                    const SizedBox(height: 20),
                    _buildPaymentInfoCard(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            _buildBottomBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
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
                  'Résumé de l\'abonnement',
                  style: TextStyle(
                    color: ColorManager.white,
                    fontSize: FontSize.s20,
                    fontWeight: FontWeightManager.bold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
                Text(
                  'Vérifiez les détails avant confirmation',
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
              Icons.receipt_long_rounded,
              color: ColorManager.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ColorManager.primary.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  ColorManager.primary.withValues(alpha: 0.1),
                  ColorManager.secondary.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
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
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  'Détails de votre abonnement',
                  style: TextStyle(
                    color: ColorManager.darkPrimary,
                    fontSize: FontSize.s18,
                    fontWeight: FontWeightManager.semiBold,
                    fontFamily: FontConstants.fontFamily,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                if (decoderNumber != null && decoderNumber!.isNotEmpty)
                  _buildDetailRow(
                    icon: Icons.router_rounded,
                    label: 'Décodeur',
                    value: decoderNumber!,
                    valueColor: ColorManager.secondary,
                  ),
                _buildDetailRow(
                  icon: Icons.subscriptions_rounded,
                  label: 'Offre',
                  value: selection.selectedPackage?.displayName ?? '',
                ),
                if (selection.selectedLanguageOption != null &&
                    selection.selectedLanguageOption?.id != 'sans_option')
                  _buildDetailRow(
                    icon: Icons.language_rounded,
                    label: 'Option',
                    value: selection.selectedLanguageOption?.displayName ?? '',
                  ),
                _buildDetailRow(
                  icon: Icons.calendar_month_rounded,
                  label: 'Durée',
                  value: selection.selectedDuration?.name ?? '',
                ),
                const SizedBox(height: 16),
                Container(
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.payments_rounded,
                            color: ColorManager.secondary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Total à payer',
                            style: TextStyle(
                              color: ColorManager.darkPrimary,
                              fontSize: FontSize.s16,
                              fontWeight: FontWeightManager.semiBold,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        PriceFormatter.formatGNF(selection.selectedPrice),
                        style: TextStyle(
                          color: ColorManager.secondary,
                          fontSize: FontSize.s20,
                          fontWeight: FontWeightManager.bold,
                          fontFamily: FontConstants.fontFamily,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selection.selectedLanguageOption == null ||
                    selection.selectedLanguageOption?.id == 'sans_option') ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ColorManager.lightBlue,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ColorManager.mediumBlue.withValues(alpha: 0.3),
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
                            'Abonnement standard sans option linguistique',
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
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ColorManager.lightBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: ColorManager.darkGrey,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: ColorManager.grey,
                fontSize: FontSize.s14,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? ColorManager.darkPrimary,
              fontSize: FontSize.s15,
              fontWeight: FontWeightManager.semiBold,
              fontFamily: FontConstants.fontFamily,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentInfoCard() {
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
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ColorManager.primary, ColorManager.darkPrimary],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.info_rounded,
                  color: ColorManager.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Information importante',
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
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ColorManager.lightBlue.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildInfoItem(
                  Icons.timer_rounded,
                  'Le traitement peut prendre quelques minutes',
                ),
                const SizedBox(height: 12),
                _buildInfoItem(
                  Icons.sms_rounded,
                  'Vous recevrez une confirmation par SMS',
                ),
                const SizedBox(height: 12),
                _buildInfoItem(
                  Icons.check_circle_outline_rounded,
                  'Votre abonnement sera activé automatiquement',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          color: ColorManager.secondary,
          size: 20,
        ),
        const SizedBox(width: 12),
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
    );
  }

  Widget _buildBottomBar(BuildContext context) {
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
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _handleConfirm(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColorManager.secondary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 3,
                  shadowColor: ColorManager.secondary.withValues(alpha: 0.3),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_rounded,
                      color: ColorManager.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Confirmer l\'abonnement',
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
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Modifier la sélection',
                style: TextStyle(
                  color: ColorManager.grey,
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

  Future<void> _handleConfirm(BuildContext context) async {
    try {
      // Validation des données
      if (selection.selectedPackage == null ||
          selection.selectedDuration == null ||
          selection.selectedPrice <= 0) {
        _showErrorSnackBar(context, 'Sélection incomplète ou montant invalide');
        return;
      }

      // Dialogue de confirmation
      final confirmed = await _showConfirmationDialog(context);
      if (!confirmed) return;

      // Loader pendant le traitement
      _showProcessingDialog(context);

      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Mapper les données pour l'API
      String offre = selection.selectedPackage?.name?.toUpperCase() ?? 'ACCESS';
      String option =
          selection.selectedLanguageOption?.id?.toUpperCase() ?? 'SANS_OPTION';
      String duree = selection.selectedDuration?.months.toString() ?? '1';

      // Appel API de réabonnement
      final result = await authProvider.processReabonnement(
        numAbonne: decoderNumber ?? '',
        offre: offre,
        duree: duree,
        option: option,
      );

      if (context.mounted) {
        Navigator.pop(context); // Fermer le loader

        // Afficher le résultat
        _showResultDialog(
          context,
          isSuccess: result['success'] == true,
          message: result['message'] ??
              (result['success'] == true
                  ? "Réabonnement effectué avec succès."
                  : "Erreur lors du réabonnement."),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Fermer le loader si ouvert
        _showResultDialog(
          context,
          isSuccess: false,
          message: "Erreur lors du réabonnement: ${e.toString()}",
        );
      }
    }
  }

  Future<bool> _showConfirmationDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            backgroundColor: ColorManager.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          ColorManager.secondary,
                          ColorManager.mediumBlue
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.payment_rounded,
                      color: ColorManager.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Confirmer le paiement',
                    style: TextStyle(
                      color: ColorManager.darkPrimary,
                      fontSize: FontSize.s20,
                      fontWeight: FontWeightManager.bold,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ColorManager.lightBlue.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        if (decoderNumber != null && decoderNumber!.isNotEmpty)
                          _buildConfirmationItem(
                            'Décodeur',
                            decoderNumber!,
                            Icons.router_rounded,
                          ),
                        _buildConfirmationItem(
                          'Offre',
                          selection.selectedPackage?.displayName ?? '',
                          Icons.subscriptions_rounded,
                        ),
                        if (selection.selectedLanguageOption != null &&
                            selection.selectedLanguageOption?.id !=
                                'sans_option')
                          _buildConfirmationItem(
                            'Option',
                            selection.selectedLanguageOption?.displayName ?? '',
                            Icons.language_rounded,
                          ),
                        _buildConfirmationItem(
                          'Durée',
                          selection.selectedDuration?.name ?? '',
                          Icons.calendar_month_rounded,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Montant total',
                          style: TextStyle(
                            color: ColorManager.darkGrey,
                            fontSize: FontSize.s14,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                        Text(
                          PriceFormatter.formatGNF(selection.selectedPrice),
                          style: TextStyle(
                            color: ColorManager.secondary,
                            fontSize: FontSize.s18,
                            fontWeight: FontWeightManager.bold,
                            fontFamily: FontConstants.fontFamily,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            'Annuler',
                            style: TextStyle(
                              color: ColorManager.grey,
                              fontSize: FontSize.s15,
                              fontWeight: FontWeightManager.medium,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorManager.secondary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Confirmer',
                            style: TextStyle(
                              color: ColorManager.white,
                              fontSize: FontSize.s15,
                              fontWeight: FontWeightManager.semiBold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ) ??
        false;
  }

  Widget _buildConfirmationItem(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: ColorManager.secondary, size: 16),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              color: ColorManager.grey,
              fontSize: FontSize.s13,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: ColorManager.darkPrimary,
                fontSize: FontSize.s13,
                fontWeight: FontWeightManager.semiBold,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  void _showProcessingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: ColorManager.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ColorManager.secondary.withValues(alpha: 0.1),
                      ColorManager.mediumBlue.withValues(alpha: 0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: CircularProgressIndicator(
                  color: ColorManager.secondary,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Traitement en cours...',
                style: TextStyle(
                  color: ColorManager.darkPrimary,
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Veuillez patienter quelques instants',
                style: TextStyle(
                  color: ColorManager.grey,
                  fontSize: FontSize.s13,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showResultDialog(
    BuildContext context, {
    required bool isSuccess,
    required String message,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: ColorManager.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isSuccess
                        ? [Colors.green, Colors.lightGreen]
                        : [ColorManager.error, Colors.redAccent],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSuccess ? Icons.check_rounded : Icons.close_rounded,
                  color: ColorManager.white,
                  size: 48,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isSuccess ? 'Succès!' : 'Erreur',
                style: TextStyle(
                  color: isSuccess ? Colors.green : ColorManager.error,
                  fontSize: FontSize.s20,
                  fontWeight: FontWeightManager.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: TextStyle(
                  color: ColorManager.darkGrey,
                  fontSize: FontSize.s14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      HomeView.routeName,
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSuccess
                        ? ColorManager.secondary
                        : ColorManager.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.home_rounded,
                        color: ColorManager.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Retour à l\'accueil',
                        style: TextStyle(
                          color: ColorManager.white,
                          fontSize: FontSize.s15,
                          fontWeight: FontWeightManager.semiBold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: ColorManager.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: ColorManager.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
