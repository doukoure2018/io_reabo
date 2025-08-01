import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class MobileSessionStatusWidget extends StatelessWidget {
  const MobileSessionStatusWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return FutureBuilder<Map<String, dynamic>?>(
          future: authProvider.getMobileSessionInfo(),
          builder: (context, snapshot) {
            // Pas de session mobile active
            if (!snapshot.hasData || snapshot.data == null) {
              return const SizedBox.shrink();
            }

            final sessionInfo = snapshot.data!;
            final bool isActive = sessionInfo['active'] ?? false;

            if (!isActive) return const SizedBox.shrink();

            final int daysRemaining = sessionInfo['daysRemaining'] ?? 0;
            final bool expiringSoon = sessionInfo['expiringSoon'] ?? false;
            final String expiryFormatted = sessionInfo['expiryFormatted'] ?? '';

            return Container(
              margin: const EdgeInsets.all(16),
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => _showSessionDetailsDialog(context, sessionInfo),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: expiringSoon
                            ? [Colors.orange.shade400, Colors.orange.shade600]
                            : [ColorManager.primary, ColorManager.darkPrimary],
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            expiringSoon ? Icons.warning : Icons.security,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                expiringSoon
                                    ? 'Session expire bientôt'
                                    : 'Session mobile active',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$daysRemaining jours restants',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          color: Colors.white.withOpacity(0.8),
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSessionDetailsDialog(
      BuildContext context, Map<String, dynamic> sessionInfo) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: ColorManager.primary),
            const SizedBox(width: 8),
            const Text('Détails de votre session'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('État', 'Active'),
            _buildDetailRow('Expire le', sessionInfo['expiryFormatted'] ?? ''),
            _buildDetailRow(
                'Jours restants', '${sessionInfo['daysRemaining']}'),
            _buildDetailRow(
                'Heures restantes', '${sessionInfo['hoursRemaining']}'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ColorManager.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: ColorManager.primary, size: 16),
                      const SizedBox(width: 8),
                      const Text(
                        'À propos de la session mobile',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Connexion automatique pendant 10 jours\n'
                    '• Pas besoin de saisir votre contact\n'
                    '• Sécurisé par vérification SMS\n'
                    '• Une nouvelle vérification sera requise à l\'expiration',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            if (sessionInfo['expiringSoon'] == true) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange, size: 16),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Votre session expire bientôt. Préparez-vous à une nouvelle vérification SMS.',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label :',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: ColorManager.darkGrey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: ColorManager.darkGrey),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget simplifié pour afficher uniquement un badge
class MobileSessionBadge extends StatelessWidget {
  const MobileSessionBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return FutureBuilder<Map<String, dynamic>?>(
          future: authProvider.getMobileSessionInfo(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data == null) {
              return const SizedBox.shrink();
            }

            final sessionInfo = snapshot.data!;
            final bool isActive = sessionInfo['active'] ?? false;

            if (!isActive) return const SizedBox.shrink();

            final int daysRemaining = sessionInfo['daysRemaining'] ?? 0;
            final bool expiringSoon = sessionInfo['expiringSoon'] ?? false;

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: expiringSoon ? Colors.orange : Colors.green,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    expiringSoon ? Icons.warning : Icons.check_circle,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$daysRemaining j',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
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
}
