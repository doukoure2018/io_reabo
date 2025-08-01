import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class USSDService {
  // Code USSD pour Canal+ : *144*6*527783*montant#
  static const String _ussdPrefix = "*144*6*527783*";
  static const String _ussdSuffix = "#";

  /// Génère le code USSD complet avec le montant
  static String generateUSSDCode(double amount) {
    final intAmount = amount.toInt();
    return "$_ussdPrefix$intAmount$_ussdSuffix";
  }

  /// Exécute le code USSD pour l'abonnement Canal+
  static Future<bool> executePaymentUSSD(double amount) async {
    try {
      final ussdCode = generateUSSDCode(amount);

      print('🔔 Tentative d\'exécution du code USSD: $ussdCode');

      // Méthode 1: Essayer avec tel: scheme
      final telUri = Uri(scheme: 'tel', path: ussdCode);
      print('📞 URI tel généré: $telUri');

      if (await canLaunchUrl(telUri)) {
        print('✅ Tel URI supporté, lancement...');
        final launched = await launchUrl(
          telUri,
          mode: LaunchMode.externalApplication, // Force l'ouverture externe
        );
        print('📱 Résultat du lancement: $launched');
        return launched;
      } else {
        print('❌ Tel URI non supporté');

        // Méthode 2: Essayer avec une URL personnalisée
        return await _tryAlternativeMethod(ussdCode);
      }
    } catch (e) {
      print('❌ Erreur lors de l\'exécution du code USSD: $e');
      return await _tryAlternativeMethod(generateUSSDCode(amount));
    }
  }

  /// Méthode alternative pour exécuter le code USSD
  static Future<bool> _tryAlternativeMethod(String ussdCode) async {
    try {
      print('🔄 Tentative méthode alternative...');

      // Méthode alternative 1: Platform Channel (nécessite du code natif)
      try {
        const platform = MethodChannel('canal_plus/ussd');
        final result = await platform.invokeMethod('executeUSSD', {
          'code': ussdCode,
        });
        print('📱 Résultat platform channel: $result');
        return result == true;
      } catch (e) {
        print('⚠️ Platform channel non disponible: $e');
      }

      // Méthode alternative 2: Copier dans le presse-papiers
      await _copyToClipboard(ussdCode);
      return true;
    } catch (e) {
      print('❌ Toutes les méthodes ont échoué: $e');
      return false;
    }
  }

  /// Copie le code USSD dans le presse-papiers comme solution de secours
  static Future<void> _copyToClipboard(String ussdCode) async {
    await Clipboard.setData(ClipboardData(text: ussdCode));
    print('📋 Code USSD copié dans le presse-papiers: $ussdCode');
  }

  /// Affiche une confirmation avant l'exécution du code USSD (version améliorée)
  static Future<bool> showUSSDConfirmation(
    BuildContext context,
    double amount,
  ) async {
    final ussdCode = generateUSSDCode(amount);

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false, // Empêche la fermeture accidentelle
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1A174A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Row(
                children: [
                  Icon(Icons.phone, color: Colors.orange),
                  SizedBox(width: 8),
                  Text(
                    'Confirmation de paiement',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Le code USSD suivant va être exécuté pour le paiement :',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 16),

                  // Container pour le code USSD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          ussdCode,
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            letterSpacing: 1.2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        // Bouton pour copier
                        TextButton.icon(
                          onPressed: () async {
                            await _copyToClipboard(ussdCode);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Code copié dans le presse-papiers'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy,
                              color: Colors.orange, size: 16),
                          label: const Text(
                            'Copier le code',
                            style:
                                TextStyle(color: Colors.orange, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'Montant: ${_formatAmount(amount)} GNF',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Instructions détaillées
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withOpacity(0.3)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info, color: Colors.blue, size: 16),
                            SizedBox(width: 6),
                            Text(
                              'Instructions:',
                              style: TextStyle(
                                color: Colors.blue,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          '1. Assurez-vous d\'avoir suffisamment de crédit\n'
                          '2. Le code s\'ouvrira dans votre app téléphone\n'
                          '3. Appuyez sur Appeler pour exécuter\n'
                          '4. Suivez les instructions à l\'écran',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                // Bouton Annuler
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                  child: const Text(
                    'Annuler',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ),

                // Bouton Confirmer
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Exécuter le code',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  /// Formate le montant pour l'affichage
  static String _formatAmount(double amount) {
    return amount.toInt().toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]} ',
        );
  }

  /// Affiche un message de succès après l'exécution du code USSD (amélioré)
  static void showUSSDSuccessMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.phone_in_talk, color: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Code USSD exécuté',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Suivez les instructions sur votre téléphone',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  /// Affiche un message d'erreur avec solutions alternatives
  static void showUSSDErrorMessage(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final ussdCode = "*144*6*527783*MONTANT#";

        return AlertDialog(
          backgroundColor: const Color(0xFF1A174A),
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text(
                'Impossible d\'exécuter le code',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Le code USSD n\'a pas pu s\'ouvrir automatiquement.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              const Text(
                'Solutions alternatives:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '1. Composez manuellement: *144*6*527783*MONTANT#\n'
                '2. Le code a été copié dans votre presse-papiers\n'
                '3. Collez-le dans votre app téléphone',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 16),

              // Bouton pour copier à nouveau
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await _copyToClipboard(ussdCode);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Code copié à nouveau'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                  icon: const Icon(Icons.copy, color: Colors.white),
                  label: const Text(
                    'Copier le code',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Compris',
                style: TextStyle(color: Colors.orange),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Méthode utilitaire pour tester si l'appareil supporte les appels USSD
  static Future<bool> canExecuteUSSD() async {
    try {
      final testUri = Uri(scheme: 'tel', path: '*100#');
      final canLaunch = await canLaunchUrl(testUri);
      print('🔍 Test support USSD: $canLaunch');
      return canLaunch;
    } catch (e) {
      print('❌ Erreur test USSD: $e');
      return false;
    }
  }

  /// Méthode de débogage pour tester différents formats d'URI
  static Future<void> debugUSSDSupport() async {
    final testCodes = [
      'tel:*144*6*527783*80000#',
      'tel://*144*6*527783*80000#',
      '*144*6*527783*80000#',
    ];

    for (final code in testCodes) {
      try {
        final uri = Uri.parse(code);
        final canLaunch = await canLaunchUrl(uri);
        print('🧪 Test $code: $canLaunch');
      } catch (e) {
        print('❌ Erreur avec $code: $e');
      }
    }
  }
}
