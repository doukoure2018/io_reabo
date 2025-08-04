// Version corrigée complète de SMSSigninView

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';
import 'package:io_reabo/providers/user_provider.dart';
import 'package:provider/provider.dart';

class SMSSigninView extends StatefulWidget {
  static const String routeName = '/sms-signin';

  const SMSSigninView({Key? key}) : super(key: key);

  @override
  State<SMSSigninView> createState() => _SMSSigninViewState();
}

class _SMSSigninViewState extends State<SMSSigninView> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  bool _isLoading = false;
  bool _isSendingSMS = false;
  bool _isVerifyingCode = false;
  bool _canResendSMS = false;

  String? _errorMessage;
  String? _verificationId;
  int _resendCountdown = 0;
  Timer? _resendTimer;

  // Variables pour la gestion automatique
  bool _autoSendTriggered = false;
  Map<String, dynamic>? _routeArguments;

  @override
  void initState() {
    super.initState();
    _initializePhone();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Récupérer les arguments de la route
    if (!_autoSendTriggered) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic>) {
        _routeArguments = args;

        // Pré-remplir le numéro si fourni
        if (args['phoneNumber'] != null) {
          _phoneController.text = args['phoneNumber'];
        }

        // Envoyer automatiquement le SMS si demandé
        if (args['autoSend'] == true && !_autoSendTriggered) {
          _autoSendTriggered = true;
          // Délai court pour que l'interface soit prête
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              _sendSMS();
            }
          });
        }
      }
    }
  }

  Future<void> _initializePhone() async {
    try {
      final authProvider = context.read<AuthProvider>();

      // Essayer de récupérer le numéro depuis plusieurs sources
      String? phone =
          await authProvider.storage.read(key: 'pending_phone_verification') ??
              await authProvider.storage.read(key: 'phone') ??
              await authProvider.storage.read(key: 'current_phone');

      if (phone != null && mounted) {
        setState(() {
          _phoneController.text = phone;
        });
      }
    } catch (e) {
      print('Erreur initialisation téléphone: $e');
    }
  }

  Future<void> _sendSMS() async {
    if (_isSendingSMS) return;

    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() {
        _errorMessage = 'Veuillez entrer votre numéro de téléphone';
      });
      return;
    }

    setState(() {
      _isSendingSMS = true;
      _errorMessage = null;
    });

    try {
      final smsProvider = context.read<SMSAuthProvider>();

      print('📱 Envoi SMS au: $phone');

      final result = await smsProvider.sendSMSVerification(phone);

      if (result.success) {
        setState(() {
          _verificationId = result.verificationId;
          _canResendSMS = false;
        });

        // Démarrer le compte à rebours
        _startResendCountdown();

        // Message de succès
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Code SMS envoyé au $phone',
                      style: const TextStyle(
                        fontFamily: FontConstants.fontFamily,
                      ),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }

        // Focus sur le champ de code
        Future.delayed(const Duration(milliseconds: 300), () {
          _codeController.clear();
          FocusScope.of(context).requestFocus(FocusNode());
        });
      } else {
        setState(() {
          _errorMessage = result.message ??
              'Erreur lors de l\'envoi du SMS'; // Utiliser message au lieu de errorMessage
        });
      }
    } catch (e) {
      print('❌ Erreur envoi SMS: $e');
      setState(() {
        _errorMessage = 'Erreur technique. Veuillez réessayer.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSendingSMS = false;
        });
      }
    }
  }

  void _startResendCountdown() {
    setState(() {
      _resendCountdown = 60; // 60 secondes
    });

    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (_resendCountdown > 0) {
          _resendCountdown--;
        } else {
          _canResendSMS = true;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _verifyCode() async {
    if (_isVerifyingCode) return;

    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'Veuillez entrer le code reçu';
      });
      return;
    }

    setState(() {
      _isVerifyingCode = true;
      _errorMessage = null;
    });

    try {
      final smsProvider = context.read<SMSAuthProvider>();
      final phone = _phoneController.text.trim();

      print('🔍 Vérification du code pour: $phone');

      // Vérifier le code
      final verifyResult = await smsProvider.verifySMSCode(
        phone,
        code,
        _verificationId,
      );

      if (verifyResult.success) {
        print('✅ Code vérifié avec succès');

        // Connexion avec SMS
        final loginResult = await smsProvider.signinWithSMS(phone);

        if (loginResult['success'] == true) {
          print('✅ Connexion SMS réussie');

          // Synchroniser avec AuthProvider si nécessaire
          await smsProvider.syncWithAuthProvider();

          // Mettre à jour UserProvider
          final userProvider = context.read<UserProvider>();
          await userProvider.fetchCurrentUser();

          if (mounted) {
            // Message de succès
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 12),
                    Text('Connexion réussie !'),
                  ],
                ),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );

            // Naviguer vers l'accueil
            Navigator.pushNamedAndRemoveUntil(
              context,
              HomeView.routeName,
              (route) => false,
            );
          }
        } else {
          setState(() {
            _errorMessage = loginResult['message'] ?? 'Erreur de connexion';
          });
        }
      } else {
        setState(() {
          _errorMessage = verifyResult.message ??
              'Code incorrect'; // Utiliser message au lieu de errorMessage
        });
      }
    } catch (e) {
      print('❌ Erreur vérification: $e');
      setState(() {
        _errorMessage = 'Erreur technique. Veuillez réessayer.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVerifyingCode = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightBlue,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: ColorManager.darkPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Vérification SMS',
          style: TextStyle(
            color: ColorManager.darkPrimary,
            fontSize: FontSize.s20,
            fontWeight: FontWeightManager.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Message selon la raison
              if (_routeArguments?['reason'] != null)
                _buildReasonMessage(_routeArguments!['reason']),

              const SizedBox(height: 30),

              // Champ téléphone
              _buildPhoneField(),

              const SizedBox(height: 20),

              // Bouton envoyer SMS
              _buildSendSMSButton(),

              if (_verificationId != null) ...[
                const SizedBox(height: 40),

                // Champ code
                _buildCodeField(),

                const SizedBox(height: 20),

                // Bouton vérifier
                _buildVerifyButton(),

                const SizedBox(height: 20),

                // Renvoyer le code
                _buildResendSection(),
              ],

              // Message d'erreur
              if (_errorMessage != null) ...[
                const SizedBox(height: 20),
                _buildErrorMessage(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReasonMessage(String reason) {
    String message = '';
    IconData icon = Icons.info;
    Color color = ColorManager.secondary;

    switch (reason) {
      case 'new_device':
        message =
            'Nouvel appareil détecté. Pour votre sécurité, veuillez confirmer votre identité.';
        icon = Icons.phone_android;
        color = Colors.orange;
        break;
      case 'session_expired':
        message = 'Votre session a expiré. Veuillez vous reconnecter.';
        icon = Icons.timer_off;
        color = Colors.blue;
        break;
      default:
        message = 'Vérification de sécurité requise.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: ColorManager
                    .darkPrimary, // Corrigé: utiliser ColorManager au lieu de color.shade800
                fontSize: FontSize.s14,
                fontWeight: FontWeightManager.medium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField() {
    return Container(
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorManager.primary.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _phoneController,
        enabled: _verificationId == null,
        keyboardType: TextInputType.phone,
        style: TextStyle(
          fontSize: FontSize.s16,
          fontWeight: FontWeightManager.medium,
        ),
        decoration: InputDecoration(
          hintText: 'Numéro de téléphone',
          prefixIcon: Icon(Icons.phone, color: ColorManager.primary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: ColorManager.white,
        ),
      ),
    );
  }

  Widget _buildSendSMSButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: (_isSendingSMS || _verificationId != null) ? null : _sendSMS,
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorManager.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: _isSendingSMS
            ? const CircularProgressIndicator(color: Colors.white)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.sms, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    _verificationId != null ? 'Code envoyé' : 'Envoyer le code',
                    style: const TextStyle(
                      fontSize: FontSize.s16,
                      fontWeight: FontWeightManager.semiBold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildCodeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Code de vérification',
          style: TextStyle(
            color: ColorManager.darkPrimary,
            fontSize: FontSize.s16,
            fontWeight: FontWeightManager.semiBold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: ColorManager.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: ColorManager.primary.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: FontSize.s20,
              fontWeight: FontWeightManager.bold,
              letterSpacing: 8,
            ),
            maxLength: 6,
            decoration: InputDecoration(
              hintText: '• • • • • •',
              counterText: '',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: ColorManager.white,
            ),
            onChanged: (value) {
              if (value.length == 6) {
                _verifyCode();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isVerifyingCode ? null : _verifyCode,
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorManager.secondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: _isVerifyingCode
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'Vérifier le code',
                style: TextStyle(
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.semiBold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildResendSection() {
    return Center(
      child: TextButton(
        onPressed: (_canResendSMS && !_isSendingSMS) ? _sendSMS : null,
        child: Text(
          _resendCountdown > 0
              ? 'Renvoyer le code dans $_resendCountdown s'
              : 'Renvoyer le code',
          style: TextStyle(
            color: _canResendSMS ? ColorManager.primary : ColorManager.grey,
            fontSize: FontSize.s14,
            fontWeight: FontWeightManager.medium,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ColorManager.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorManager.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: ColorManager.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: ColorManager.error,
                fontSize: FontSize.s13,
                fontWeight: FontWeightManager.medium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
