import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/service/bio_authentication_service.dart';
import 'package:provider/provider.dart';

class BiometricSettingsScreen extends StatefulWidget {
  const BiometricSettingsScreen({super.key});

  @override
  _BiometricSettingsScreenState createState() =>
      _BiometricSettingsScreenState();
}

class _BiometricSettingsScreenState extends State<BiometricSettingsScreen> {
  final BiometricAuthService _biometricService = BiometricAuthService();

  bool _isBiometricAvailable = false;
  bool _isBiometricEnabled = false;
  bool _isLoading = false;
  String _biometricType = 'Biométrie';

  @override
  void initState() {
    super.initState();
    _initializeBiometricState();
  }

  Future<void> _initializeBiometricState() async {
    try {
      final authProvider = context.read<AuthProvider>();

      final isAvailable = await _biometricService.isBiometricAvailable();
      final isEnabled = await authProvider.isBiometricEnabled();
      final biometricType = await _biometricService.getPrimaryBiometricType();

      if (mounted) {
        setState(() {
          _isBiometricAvailable = isAvailable;
          _isBiometricEnabled = isEnabled;
          _biometricType = biometricType;
        });
      }
    } catch (e) {
      print('Erreur lors de l\'initialisation de l\'état biométrique: $e');
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();

      if (value) {
        final contact = await authProvider.storage.read(key: 'phone') ??
            await authProvider.storage.read(key: 'contact') ??
            await _getContactFromUser();

        if (contact == null) {
          _showErrorDialog(
              'Impossible de récupérer vos informations de contact');
          return;
        }

        final success = await _biometricService.enableBiometricAuth(contact);

        if (success) {
          setState(() {
            _isBiometricEnabled = true;
          });
          _showSuccessMessage(
              'Authentification biométrique activée avec succès');
          HapticFeedback.heavyImpact();
        } else {
          _showErrorDialog(
              'Échec de l\'activation de l\'authentification biométrique');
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
      _showErrorDialog('Une erreur s\'est produite: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<String?> _getContactFromUser() async {
    String? contact;
    await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final TextEditingController controller = TextEditingController();
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Contact requis',
            style: TextStyle(
              fontFamily: FontConstants.fontFamily,
              fontWeight: FontWeightManager.bold,
              fontSize: FontSize.s18,
              color: ColorManager.primary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Veuillez saisir votre numéro de contact pour activer la biométrie :',
                style: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  fontSize: FontSize.s14,
                  color: ColorManager.darkGrey,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Numéro de contact',
                  labelStyle: TextStyle(
                    fontFamily: FontConstants.fontFamily,
                    color: ColorManager.grey,
                  ),
                  border: const OutlineInputBorder(),
                ),
                style: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  color: ColorManager.darkGrey,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Annuler',
                style: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  color: ColorManager.grey,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                contact = controller.text.trim();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.primary,
                foregroundColor: ColorManager.white,
                textStyle: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.semiBold,
                  fontSize: FontSize.s16,
                ),
              ),
              child: Text('Confirmer'),
            ),
          ],
        );
      },
    );
    return contact;
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: ColorManager.white), // 🔥
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.medium,
                  color: ColorManager.white,
                  fontSize: FontSize.s14,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: ColorManager.primary, // 🔥
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.error_outline, color: ColorManager.error),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  'Erreur',
                  style: TextStyle(
                    fontFamily: FontConstants.fontFamily,
                    fontWeight: FontWeightManager.bold,
                    color: ColorManager.error,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: FontConstants.fontFamily,
              color: ColorManager.darkGrey,
              fontSize: FontSize.s14,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'OK',
                style: TextStyle(
                  color: ColorManager.primary,
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showBiometricInfoDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.info_outline, color: ColorManager.primary),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  'Authentification biométrique',
                  style: TextStyle(
                    fontFamily: FontConstants.fontFamily,
                    fontWeight: FontWeightManager.bold,
                    fontSize: FontSize.s16,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'L\'authentification biométrique vous permet de vous connecter rapidement et en toute sécurité en utilisant $_biometricType.',
                style: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  fontSize: FontSize.s14,
                  color: ColorManager.darkGrey,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Avantages :',
                style: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.bold,
                  fontSize: FontSize.s14,
                  color: ColorManager.primary,
                ),
              ),
              const SizedBox(height: 8),
              _buildInfoPoint('• Connexion rapide et sécurisée'),
              _buildInfoPoint('• Pas besoin de saisir votre contact'),
              _buildInfoPoint('• Protection renforcée de votre compte'),
              const SizedBox(height: 16),
              Text(
                'Vos données biométriques sont stockées localement sur votre appareil et ne sont jamais transmises à nos serveurs.',
                style: TextStyle(
                  fontFamily: FontConstants.fontFamily,
                  fontSize: FontSize.s12,
                  color: ColorManager.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Compris',
                style: TextStyle(
                  color: ColorManager.primary,
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: FontConstants.fontFamily,
          fontSize: FontSize.s13,
          color: ColorManager.darkGrey,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightGrey,
      appBar: AppBar(
        backgroundColor: ColorManager.primary,
        elevation: 0,
        title: Text(
          'Sécurité',
          style: TextStyle(
            color: ColorManager.white,
            fontSize: FontSize.s20,
            fontWeight: FontWeightManager.bold,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Authentification',
                style: TextStyle(
                  fontSize: FontSize.s18,
                  fontWeight: FontWeightManager.bold,
                  color: ColorManager.darkGrey,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ),
            _buildBiometricCard(),
            const SizedBox(height: 24),
            _buildSecurityOptionsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildBiometricCard() {
    if (!_isBiometricAvailable) {
      return _buildUnavailableCard();
    }

    return Container(
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorManager.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _isBiometricEnabled
                        ? ColorManager.primary.withOpacity(0.1)
                        : ColorManager.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.fingerprint,
                    color: _isBiometricEnabled
                        ? ColorManager.primary
                        : ColorManager.grey,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Authentification $_biometricType',
                              style: TextStyle(
                                fontSize: FontSize.s18,
                                fontWeight: FontWeightManager.bold,
                                color: ColorManager.darkGrey,
                                fontFamily: FontConstants.fontFamily,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _showBiometricInfoDialog,
                            child: Icon(
                              Icons.info_outline,
                              size: 18,
                              color: ColorManager.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isBiometricEnabled
                            ? 'Connexion rapide activée'
                            : 'Connexion rapide désactivée',
                        style: TextStyle(
                          fontSize: FontSize.s14,
                          color: _isBiometricEnabled
                              ? ColorManager.primary
                              : ColorManager.grey,
                          fontFamily: FontConstants.fontFamily,
                          fontWeight: FontWeightManager.medium,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _isLoading
                    ? SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            ColorManager.primary,
                          ),
                        ),
                      )
                    : Switch.adaptive(
                        value: _isBiometricEnabled,
                        onChanged: _toggleBiometric,
                        activeColor: ColorManager.primary,
                        activeTrackColor: ColorManager.primary.withOpacity(0.3),
                      ),
              ],
            ),
            if (_isBiometricEnabled) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ColorManager.primary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ColorManager.primary.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.security,
                      size: 20,
                      color: ColorManager.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Votre connexion est sécurisée par $_biometricType',
                        style: TextStyle(
                          fontSize: FontSize.s14,
                          color: ColorManager.primary,
                          fontWeight: FontWeightManager.medium,
                          fontFamily: FontConstants.fontFamily,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildUnavailableCard() {
    return Container(
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorManager.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: ColorManager.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.fingerprint_outlined,
                color: ColorManager.grey,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Authentification biométrique',
                    style: TextStyle(
                      fontSize: FontSize.s18,
                      fontWeight: FontWeightManager.bold,
                      color: ColorManager.grey,
                      fontFamily: FontConstants.fontFamily,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Non disponible sur cet appareil',
                    style: TextStyle(
                      fontSize: FontSize.s14,
                      color: ColorManager.grey,
                      fontFamily: FontConstants.fontFamily,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.block,
              color: ColorManager.grey,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityOptionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            'Autres options',
            style: TextStyle(
              fontSize: FontSize.s18,
              fontWeight: FontWeightManager.bold,
              color: ColorManager.darkGrey,
              fontFamily: FontConstants.fontFamily,
            ),
          ),
        ),
        _buildSecurityOption(
          icon: Icons.phone,
          title: 'Modifier le contact',
          subtitle: 'Changer votre numéro de connexion',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Fonctionnalité à implémenter',
                  style: TextStyle(
                    fontFamily: FontConstants.fontFamily,
                    color: ColorManager.white,
                  ),
                ),
                backgroundColor: ColorManager.primary,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildSecurityOption(
          icon: Icons.history,
          title: 'Historique de sécurité',
          subtitle: 'Voir les connexions récentes',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Fonctionnalité à implémenter',
                  style: TextStyle(
                    fontFamily: FontConstants.fontFamily,
                    color: ColorManager.white,
                  ),
                ),
                backgroundColor: ColorManager.primary,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSecurityOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorManager.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: ColorManager.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: ColorManager.primary,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: FontSize.s16,
            fontWeight: FontWeightManager.bold,
            color: ColorManager.darkGrey,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: FontSize.s13,
            color: ColorManager.grey,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: ColorManager.grey,
        ),
        onTap: onTap,
      ),
    );
  }
}
