import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:gal/gal.dart';
import 'dart:io';

class ShareOptionsDialog extends StatelessWidget {
  final String imagePath;
  final String textMessage;

  const ShareOptionsDialog({
    super.key,
    required this.imagePath,
    required this.textMessage,
  });

  Future<void> _shareToWhatsApp(BuildContext context) async {
    final whatsappUrl = Uri.parse(
      'whatsapp://send?text=${Uri.encodeComponent(textMessage)}',
    );

    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl);
    } else {
      // Fallback: ouvrir WhatsApp Web
      final webUrl = Uri.parse(
        'https://web.whatsapp.com/send?text=${Uri.encodeComponent(textMessage)}',
      );
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _shareToTelegram(BuildContext context) async {
    final telegramUrl = Uri.parse(
      'tg://msg?text=${Uri.encodeComponent(textMessage)}',
    );

    if (await canLaunchUrl(telegramUrl)) {
      await launchUrl(telegramUrl);
    } else {
      // Fallback: ouvrir Telegram Web
      final webUrl = Uri.parse(
        'https://t.me/share/url?text=${Uri.encodeComponent(textMessage)}',
      );
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _shareToMessenger(BuildContext context) async {
    final messengerUrl = Uri.parse(
      'fb-messenger://share?link=${Uri.encodeComponent(textMessage)}',
    );

    if (await canLaunchUrl(messengerUrl)) {
      await launchUrl(messengerUrl);
    } else {
      // Fallback pour le web
      final webUrl = Uri.parse(
        'https://www.facebook.com/dialog/send?link=${Uri.encodeComponent("https://io-reabo.com")}&app_id=YOUR_APP_ID&redirect_uri=${Uri.encodeComponent("https://io-reabo.com")}',
      );
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _shareToSMS(BuildContext context) async {
    final smsUrl = Uri.parse(
      'sms:?body=${Uri.encodeComponent(textMessage)}',
    );
    await launchUrl(smsUrl);
  }

  Future<void> _shareToEmail(BuildContext context) async {
    final emailUrl = Uri.parse(
      'mailto:?subject=${Uri.encodeComponent("Reçu de transaction IO REABO")}&body=${Uri.encodeComponent(textMessage)}',
    );
    await launchUrl(emailUrl);
  }

  Future<void> _copyToClipboard(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: textMessage));
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Reçu copié dans le presse-papiers',
          style: TextStyle(fontFamily: FontConstants.fontFamily),
        ),
        backgroundColor: ColorManager.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Future<void> _saveToGallery(BuildContext context) async {
    try {
      // Vérifier les permissions
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          throw Exception('Permission refusée');
        }
      }

      // Sauvegarder l'image
      await Gal.putImage(imagePath, album: 'IO REABO');

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reçu téléchargé avec succès dans la galerie',
            style: TextStyle(fontFamily: FontConstants.fontFamily),
          ),
          backgroundColor: ColorManager.secondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erreur lors du téléchargement du reçu',
            style: TextStyle(fontFamily: FontConstants.fontFamily),
          ),
          backgroundColor: ColorManager.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Partager le reçu',
                  style: TextStyle(
                    fontSize: FontSize.s18,
                    fontWeight: FontWeightManager.bold,
                    color: ColorManager.darkPrimary,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: ColorManager.grey),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Options de partage
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 4,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.8,
              children: [
                _buildShareOption(
                  icon: Icons.chat,
                  label: 'WhatsApp',
                  color: const Color(0xFF25D366),
                  onTap: () => _shareToWhatsApp(context),
                ),
                _buildShareOption(
                  icon: Icons.telegram,
                  label: 'Telegram',
                  color: const Color(0xFF2AABEE),
                  onTap: () => _shareToTelegram(context),
                ),
                _buildShareOption(
                  icon: Icons.message_rounded,
                  label: 'SMS',
                  color: ColorManager.secondary,
                  onTap: () => _shareToSMS(context),
                ),
                _buildShareOption(
                  icon: Icons.email_rounded,
                  label: 'Email',
                  color: ColorManager.primary,
                  onTap: () => _shareToEmail(context),
                ),
                _buildShareOption(
                  icon: Icons.facebook,
                  label: 'Messenger',
                  color: const Color(0xFF0084FF),
                  onTap: () => _shareToMessenger(context),
                ),
                _buildShareOption(
                  icon: Icons.copy_rounded,
                  label: 'Copier',
                  color: ColorManager.darkGrey,
                  onTap: () => _copyToClipboard(context),
                ),
                _buildShareOption(
                  icon: Icons.download_rounded,
                  label: 'Télécharger',
                  color: ColorManager.mediumBlue,
                  onTap: () => _saveToGallery(context),
                ),
                _buildShareOption(
                  icon: Icons.more_horiz_rounded,
                  label: 'Plus',
                  color: ColorManager.grey,
                  onTap: () {
                    Navigator.pop(context, 'share_default');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShareOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: FontSize.s11,
              color: ColorManager.darkGrey,
              fontFamily: FontConstants.fontFamily,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
