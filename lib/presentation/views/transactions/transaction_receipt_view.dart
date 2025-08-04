import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:io_reabo/models/transactionDto.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/transactions/share_options_dialog.dart';
import 'package:share_plus/share_plus.dart';
import 'package:screenshot/screenshot.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class TransactionReceiptView extends StatefulWidget {
  final TransactionDto transaction;

  const TransactionReceiptView({
    super.key,
    required this.transaction,
  });

  @override
  State<TransactionReceiptView> createState() => _TransactionReceiptViewState();
}

class _TransactionReceiptViewState extends State<TransactionReceiptView> {
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isSharing = false;

  Map<String, dynamic> _getTransactionDisplay() {
    String type = 'Réabonnement';
    IconData icon = Icons.refresh_rounded;
    List<Color> gradient = [ColorManager.secondary, ColorManager.mediumBlue];

    if (widget.transaction.amountGnf != null &&
        widget.transaction.amountGnf! < 0) {
      type = 'Paiement';
      icon = Icons.payment_rounded;
      gradient = [ColorManager.error, Colors.pink];
    }

    if (widget.transaction.packageId != null) {
      switch (widget.transaction.packageId!.toLowerCase()) {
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
      }
    }

    return {
      'type': type,
      'icon': icon,
      'gradient': gradient,
    };
  }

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

  Future<void> _shareReceipt() async {
    if (_isSharing) return;

    setState(() {
      _isSharing = true;
    });

    try {
      // Capturer le reçu en image
      final Uint8List? image = await _screenshotController.capture(
        delay: const Duration(milliseconds: 100),
        pixelRatio: 3.0,
      );

      if (image != null) {
        // Sauvegarder temporairement l'image
        final tempDir = await getTemporaryDirectory();
        final file = await File(
                '${tempDir.path}/recu_transaction_${widget.transaction.id ?? DateTime.now().millisecondsSinceEpoch}.png')
            .create();
        await file.writeAsBytes(image);

        // Préparer le texte du message
        final amount = widget.transaction.amountGnf ?? 0;
        final isPositive = amount >= 0;
        final formattedAmount =
            NumberFormat('#,##0', 'fr_FR').format(amount.abs());
        final dateStr = widget.transaction.transactionDate != null
            ? DateFormat('dd/MM/yyyy à HH:mm')
                .format(widget.transaction.transactionDate!)
            : 'Date inconnue';

        final message = '''
Reçu de transaction IO REABO

Type: ${_getTransactionDisplay()['type']}
Montant: ${isPositive ? '+' : '-'}$formattedAmount GNF
Date: $dateStr
Statut: ${_getStatusText(widget.transaction.status)}
${widget.transaction.decoderNumber != null ? 'Décodeur: ${widget.transaction.decoderNumber}' : ''}

Merci d'utiliser IO REABO!
''';

        // Afficher la boîte de dialogue avec les options de partage
        if (mounted) {
          final result = await showDialog<String>(
            context: context,
            builder: (context) => ShareOptionsDialog(
              imagePath: file.path,
              textMessage: message,
            ),
          );

          // Si l'utilisateur a sélectionné "Plus", utiliser le partage par défaut
          if (result == 'share_default' && mounted) {
            await Share.shareXFiles(
              [XFile(file.path)],
              text: message,
              subject: 'Reçu de transaction IO REABO',
            );
          }

          // Supprimer le fichier temporaire après partage
          await file.delete();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur lors du partage: $e',
              style: const TextStyle(fontFamily: FontConstants.fontFamily),
            ),
            backgroundColor: ColorManager.error,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayInfo = _getTransactionDisplay();
    final amount = widget.transaction.amountGnf ?? 0;
    final isPositive = amount >= 0;

    return Scaffold(
      backgroundColor: ColorManager.lightBlue,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Reçu de transaction',
          style: TextStyle(
            color: ColorManager.darkPrimary,
            fontSize: FontSize.s20,
            fontWeight: FontWeightManager.bold,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: ColorManager.darkPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: _isSharing
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(ColorManager.primary),
                    ),
                  )
                : Icon(Icons.share_rounded, color: ColorManager.primary),
            onPressed: _isSharing ? null : _shareReceipt,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Reçu principal
            Screenshot(
              controller: _screenshotController,
              child: Container(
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
                    // En-tête du reçu
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: displayInfo['gradient'] as List<Color>,
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Logo IO REABO
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: ColorManager.white.withValues(alpha: 0.2),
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
                            'IO REABO',
                            style: TextStyle(
                              color: ColorManager.white,
                              fontSize: FontSize.s24,
                              fontWeight: FontWeightManager.bold,
                              fontFamily: FontConstants.fontFamily,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'REÇU DE TRANSACTION',
                            style: TextStyle(
                              color: ColorManager.white.withValues(alpha: 0.9),
                              fontSize: FontSize.s14,
                              fontWeight: FontWeightManager.medium,
                              fontFamily: FontConstants.fontFamily,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Corps du reçu
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          // Montant principal
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                Text(
                                  isPositive ? 'Montant reçu' : 'Montant payé',
                                  style: TextStyle(
                                    color: ColorManager.grey,
                                    fontSize: FontSize.s14,
                                    fontFamily: FontConstants.fontFamily,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${isPositive ? '+' : '-'}${NumberFormat('#,##0', 'fr_FR').format(amount.abs())}',
                                  style: TextStyle(
                                    color: isPositive
                                        ? Colors.green.shade600
                                        : ColorManager.error,
                                    fontSize: 36,
                                    fontWeight: FontWeightManager.bold,
                                    fontFamily: FontConstants.fontFamily,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'GNF',
                                  style: TextStyle(
                                    color: ColorManager.darkGrey,
                                    fontSize: FontSize.s16,
                                    fontWeight: FontWeightManager.medium,
                                    fontFamily: FontConstants.fontFamily,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Ligne de séparation
                          Container(
                            height: 1,
                            color: ColorManager.lightGrey,
                            margin: const EdgeInsets.symmetric(vertical: 20),
                          ),

                          // Détails de la transaction
                          _buildDetailRow('Type de transaction',
                              displayInfo['type'] as String),
                          _buildDetailRow(
                            'Date & Heure',
                            widget.transaction.transactionDate != null
                                ? DateFormat('dd/MM/yyyy à HH:mm')
                                    .format(widget.transaction.transactionDate!)
                                : 'Non disponible',
                          ),
                          _buildDetailRow('Statut',
                              _getStatusText(widget.transaction.status),
                              valueColor:
                                  _getStatusColor(widget.transaction.status)),

                          if (widget.transaction.id != null)
                            _buildDetailRow('ID Transaction',
                                widget.transaction.id! as String),

                          if (widget.transaction.decoderNumber != null)
                            _buildDetailRow('Numéro décodeur',
                                widget.transaction.decoderNumber!),

                          if (widget.transaction.referenceNumber != null)
                            _buildDetailRow('Référence',
                                widget.transaction.referenceNumber!),

                          // QR Code ou code-barres (optionnel)
                          if (widget.transaction.id != null) ...[
                            const SizedBox(height: 24),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: ColorManager.lightBlue
                                    .withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.qr_code_rounded,
                                    size: 60,
                                    color: ColorManager.darkPrimary
                                        .withValues(alpha: 0.3),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    widget.transaction.id! as String,
                                    style: TextStyle(
                                      color: ColorManager.darkGrey,
                                      fontSize: FontSize.s10,
                                      fontFamily: FontConstants.fontFamily,
                                      fontWeight: FontWeightManager.medium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // Message de remerciement
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  ColorManager.primary.withValues(alpha: 0.05),
                                  ColorManager.secondary
                                      .withValues(alpha: 0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Merci d\'utiliser IO REABO',
                              style: TextStyle(
                                color: ColorManager.darkPrimary,
                                fontSize: FontSize.s14,
                                fontWeight: FontWeightManager.semiBold,
                                fontFamily: FontConstants.fontFamily,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Boutons d'action
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isSharing ? null : _shareReceipt,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorManager.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.share_rounded, color: Colors.white),
                    label: Text(
                      'Partager le reçu',
                      style: TextStyle(
                        color: ColorManager.white,
                        fontSize: FontSize.s15,
                        fontWeight: FontWeightManager.semiBold,
                        fontFamily: FontConstants.fontFamily,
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

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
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
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? ColorManager.darkPrimary,
                fontSize: FontSize.s14,
                fontWeight: FontWeightManager.semiBold,
                fontFamily: FontConstants.fontFamily,
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
