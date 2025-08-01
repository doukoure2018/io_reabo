import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';
import 'package:io_reabo/providers/user_provider.dart';
import 'package:provider/provider.dart';
import 'dart:async';

enum SMSAuthStep { phone, verification, success }

class SMSSigninView extends StatefulWidget {
  static const String routeName = '/sms-signin';

  const SMSSigninView({super.key});

  @override
  _SMSSigninViewState createState() => _SMSSigninViewState();
}

class _SMSSigninViewState extends State<SMSSigninView>
    with TickerProviderStateMixin {
  // Controllers
  final TextEditingController _phoneController = TextEditingController();
  final List<TextEditingController> _codeControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _codeFocusNodes = List.generate(6, (_) => FocusNode());

  // State
  SMSAuthStep _currentStep = SMSAuthStep.phone;
  bool _isLoading = false;
  bool _isResending = false;
  String? _errorMessage;
  String? _validationError;
  String? _phoneNumber;
  int _resendCountdown = 0;
  Timer? _resendTimer;
  String? _verificationId;

  // Animation controllers
  late AnimationController _slideController;
  late AnimationController _successController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _successScaleAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupTextControllerListeners();
    _checkPendingPhoneVerification();
  }

  // Nouvelle méthode pour pré-remplir le numéro si venant de signin_view
  Future<void> _checkPendingPhoneVerification() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final pendingPhone =
          await authProvider.storage.read(key: 'pending_phone_verification');

      if (pendingPhone != null && pendingPhone.isNotEmpty) {
        // Pré-remplir le numéro
        _phoneController.text = pendingPhone;

        // Effacer la valeur stockée
        await authProvider.storage.delete(key: 'pending_phone_verification');

        // Optionnel : Auto-envoyer le SMS après un court délai
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && _phoneController.text.isNotEmpty) {
            _requestSMSCode();
          }
        });
      }
    } catch (e) {
      print('Erreur vérification téléphone en attente: $e');
    }
  }

  void _initializeAnimations() {
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _successController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInOut,
    ));

    _successScaleAnimation = CurvedAnimation(
      parent: _successController,
      curve: Curves.elasticOut,
    );
  }

  void _setupTextControllerListeners() {
    _phoneController.addListener(() {
      if (_validationError != null && _phoneController.text.isNotEmpty) {
        setState(() {
          _validationError = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    for (var controller in _codeControllers) {
      controller.dispose();
    }
    for (var focusNode in _codeFocusNodes) {
      focusNode.dispose();
    }
    _slideController.dispose();
    _successController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  // Étape 1: Demander le numéro de téléphone
  Future<void> _requestSMSCode() async {
    final phone = _phoneController.text.trim();

    if (!_validatePhoneNumber(phone)) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _validationError = null;
    });

    try {
      final smsAuthProvider = context.read<SMSAuthProvider>();

      // Normaliser le numéro vers format international
      final normalizedPhone = smsAuthProvider.normalizePhoneNumber(phone);

      print('📱 Numéro saisi: $phone');
      print('🔄 Numéro normalisé: $normalizedPhone');
      print(
          '🎯 Numéro affiché: ${smsAuthProvider.formatPhoneForDisplay(normalizedPhone)}');

      // Vérifier que le numéro existe dans la base
      final contactExists =
          await smsAuthProvider.verifyContact(normalizedPhone);

      if (!contactExists) {
        setState(() {
          _errorMessage = 'Ce numéro n\'est pas enregistré dans notre système';
        });
        return;
      }

      // Envoyer le code SMS
      final result = await smsAuthProvider.sendSMSVerification(normalizedPhone);

      if (result.success) {
        _phoneNumber = normalizedPhone;
        _verificationId = result.verificationId;
        _goToVerificationStep();
        _startResendCountdown();

        // Afficher message de succès avec format affiché
        _showSuccessSnackBar(
            'Code SMS envoyé au ${smsAuthProvider.formatPhoneForDisplay(normalizedPhone)}');
      } else {
        setState(() {
          _errorMessage = smsAuthProvider.getErrorMessage(result.message);
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur de connexion. Veuillez réessayer.';
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  // Étape 2: Vérifier le code SMS
  Future<void> _verifyCode() async {
    final code = _codeControllers.map((c) => c.text).join();

    if (code.length != 6) {
      setState(() {
        _errorMessage = 'Veuillez saisir le code complet';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final smsAuthProvider = context.read<SMSAuthProvider>();

      // Vérifier le code SMS
      final result = await smsAuthProvider.verifySMSCode(
          _phoneNumber!, code, _verificationId);

      if (result.success) {
        // Code valide, connexion avec création de session mobile
        final loginResult = await smsAuthProvider.signinWithSMS(_phoneNumber!);

        if (loginResult['success'] == true) {
          // Synchroniser avec AuthProvider
          final authProvider = context.read<AuthProvider>();
          if (smsAuthProvider.isLogged) {
            // Copier les données de session
            authProvider.token = smsAuthProvider.token;
            authProvider.refreshToken = smsAuthProvider.refreshToken;
            authProvider.isLogged = true;
            authProvider.notifyListeners();
          }

          // Mettre à jour UserProvider
          try {
            final userProvider = context.read<UserProvider>();
            await userProvider.fetchCurrentUser();
          } catch (e) {
            print('⚠️ Erreur UserProvider: $e');
          }

          // Afficher le dialogue de succès
          _showSessionCreatedDialog();

          // Attendre et naviguer
          await Future.delayed(const Duration(seconds: 2));

          if (mounted) {
            Navigator.of(context).pushNamedAndRemoveUntil(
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
          _errorMessage = smsAuthProvider.getErrorMessage(result.message);
        });
        _clearCodeFields();
      }
    } catch (e) {
      print('❌ Erreur _verifyCode: $e');
      setState(() {
        _errorMessage = 'Erreur de vérification. Veuillez réessayer.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Nouvelle méthode pour afficher le dialogue de session créée
  void _showSessionCreatedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 50,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Connexion réussie !',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: ColorManager.darkGrey,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ColorManager.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer, color: ColorManager.primary, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Session valide pendant 10 jours',
                        style: TextStyle(
                          color: ColorManager.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Vous n\'aurez pas besoin de vous reconnecter pendant cette période',
                    style: TextStyle(
                      fontSize: 12,
                      color: ColorManager.darkGrey.withOpacity(0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Renvoyer le code SMS
  Future<void> _resendCode() async {
    if (_isResending || _resendCountdown > 0) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final smsAuthProvider = context.read<SMSAuthProvider>();
      final result = await smsAuthProvider.sendSMSVerification(_phoneNumber!);

      if (result.success) {
        _verificationId = result.verificationId;
        _startResendCountdown();
        _showSuccessSnackBar('Code SMS renvoyé avec succès');
      } else {
        setState(() {
          _errorMessage = smsAuthProvider.getErrorMessage(result.message);
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur de connexion';
      });
    }

    setState(() {
      _isResending = false;
    });
  }

  // Validation du numéro de téléphone
  bool _validatePhoneNumber(String phone) {
    if (phone.isEmpty) {
      setState(() {
        _validationError = 'Veuillez saisir votre numéro de téléphone';
      });
      return false;
    }

    final smsAuthProvider = context.read<SMSAuthProvider>();
    final error = smsAuthProvider.getPhoneValidationError(phone);

    if (error.isNotEmpty) {
      setState(() {
        _validationError = error;
      });
      return false;
    }

    return true;
  }

  // Navigation et helpers
  void _goToVerificationStep() {
    setState(() {
      _currentStep = SMSAuthStep.verification;
    });
    _slideController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_codeFocusNodes.isNotEmpty) {
        _codeFocusNodes[0].requestFocus();
      }
    });
  }

  void _goBackToPhone() {
    setState(() {
      _currentStep = SMSAuthStep.phone;
      _errorMessage = null;
      _validationError = null;
    });
    _slideController.reverse();
    _clearCodeFields();
  }

  void _startResendCountdown() {
    _resendCountdown = 60;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _resendCountdown--;
        if (_resendCountdown <= 0) {
          timer.cancel();
        }
      });
    });
  }

  void _clearCodeFields() {
    for (var controller in _codeControllers) {
      controller.clear();
    }
    if (_codeFocusNodes.isNotEmpty) {
      _codeFocusNodes[0].requestFocus();
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _onCodeChanged(int index, String value) {
    if (value.isNotEmpty) {
      if (index < 5) {
        _codeFocusNodes[index + 1].requestFocus();
      } else {
        // Code complet, vérifier automatiquement
        _verifyCode();
      }
    } else if (value.isEmpty && index > 0) {
      _codeFocusNodes[index - 1].requestFocus();
    }

    // Effacer l'erreur dès qu'on tape
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ColorManager.primary,
              ColorManager.darkPrimary,
              ColorManager.secondary,
            ],
          ),
        ),
        child: Stack(
          children: [
            _buildGeometricShapes(),
            SafeArea(
              child: Column(
                children: [
                  _buildAppBar(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const SizedBox(height: 40),
                          _buildHeader(),
                          const SizedBox(height: 50),
                          _buildContent(),
                          const SizedBox(height: 30),
                          _buildErrorMessage(),
                          const SizedBox(height: 30),
                          if (_currentStep == SMSAuthStep.verification)
                            _buildResendSection(),
                        ],
                      ),
                    ),
                  ),
                  _buildSecurityFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (_currentStep == SMSAuthStep.verification) {
                _goBackToPhone();
              } else {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const Spacer(),
          if (_currentStep == SMSAuthStep.verification)
            Text(
              'Étape 2/2',
              style: TextStyle(
                color: ColorManager.white.withOpacity(0.8),
                fontSize: FontSize.s14,
              ),
            )
          else if (_currentStep == SMSAuthStep.phone)
            Text(
              'Étape 1/2',
              style: TextStyle(
                color: ColorManager.white.withOpacity(0.8),
                fontSize: FontSize.s14,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    String title;
    String subtitle;
    IconData icon;

    // Vérifier si on vient de signin_view
    bool isFromSignin =
        _phoneController.text.isNotEmpty && _currentStep == SMSAuthStep.phone;

    switch (_currentStep) {
      case SMSAuthStep.phone:
        title = isFromSignin ? 'Vérification requise' : 'Connexion Sécurisée';
        subtitle = isFromSignin
            ? 'Une vérification par SMS est nécessaire\npour sécuriser votre compte'
            : 'Saisissez votre numéro de téléphone guinéen\nFormat: 621-091-895';
        icon = Icons.phone_android;
        break;
      case SMSAuthStep.verification:
        title = 'Code de Vérification';
        final smsAuthProvider = context.read<SMSAuthProvider>();
        final displayPhone =
            smsAuthProvider.formatPhoneForDisplay(_phoneNumber ?? '');
        subtitle =
            'Saisissez le code à 6 chiffres envoyé au\n+224 $displayPhone';
        icon = Icons.sms;
        break;
      case SMSAuthStep.success:
        title = 'Connexion Réussie';
        subtitle = 'Session mobile activée pour 10 jours';
        icon = Icons.check_circle;
        break;
    }

    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: _currentStep == SMSAuthStep.success
                ? Colors.green.withOpacity(0.2)
                : ColorManager.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: _currentStep == SMSAuthStep.success
                ? Colors.green.shade300
                : ColorManager.white,
            size: 40,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          title,
          style: TextStyle(
            color: ColorManager.white,
            fontSize: 28,
            fontFamily: FontConstants.fontFamily,
            fontWeight: FontWeightManager.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          subtitle,
          style: TextStyle(
            color: ColorManager.white.withOpacity(0.8),
            fontSize: FontSize.s16,
            fontFamily: FontConstants.fontFamily,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (_currentStep == SMSAuthStep.success) {
      return ScaleTransition(
        scale: _successScaleAnimation,
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 10,
              ),
            ],
          ),
          child: const Icon(
            Icons.check,
            color: Colors.white,
            size: 60,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: ColorManager.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: _currentStep == SMSAuthStep.phone
          ? _buildPhoneInput()
          : _buildCodeInput(),
    );
  }

  Widget _buildPhoneInput() {
    return Column(
      children: [
        Text(
          'Numéro de téléphone',
          style: TextStyle(
            fontSize: FontSize.s18,
            fontWeight: FontWeightManager.bold,
            color: ColorManager.darkGrey,
          ),
        ),
        const SizedBox(height: 20),

        // Nouveau champ avec format guinéen
        _buildGuineaPhoneField(),

        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _requestSMSCode,
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorManager.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    'Recevoir le code SMS',
                    style: TextStyle(
                      fontSize: FontSize.s16,
                      fontWeight: FontWeightManager.bold,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  void _onPhoneChanged(String value) {
    final smsAuthProvider = context.read<SMSAuthProvider>();

    // Formater automatiquement le texte
    final formatted = smsAuthProvider.formatPhoneForInput(value);

    // Mettre à jour si le format a changé
    if (formatted != value) {
      _phoneController.value = _phoneController.value.copyWith(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }

    // Validation en temps réel
    setState(() => _validationError = null);

    // Validation complète si le numéro est complet
    if (formatted.replaceAll('-', '').length == 9) {
      final error = smsAuthProvider.getPhoneValidationError(formatted);
      if (error.isNotEmpty) {
        setState(() => _validationError = error);
      }
    }
  }

  Widget _buildGuineaPhoneField() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: _phoneController,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.done,
        maxLength: 11, // XXX-XXX-XXX = 11 caractères
        onFieldSubmitted: (_) => _requestSMSCode(),
        onChanged: _onPhoneChanged,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
          color: ColorManager.darkGrey,
        ),
        decoration: InputDecoration(
          hintText: _getPhoneHint(),
          hintStyle: TextStyle(
            color: ColorManager.grey.withOpacity(0.5),
            fontSize: 18,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.only(left: 16, right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drapeau Guinée (emoji ou container coloré)
                Container(
                  width: 28,
                  height: 20,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFFF0000), // Rouge
                        Color(0xFFFFFF00), // Jaune
                        Color(0xFF00FF00), // Vert
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: ColorManager.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: ColorManager.primary.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '+224',
                    style: TextStyle(
                      color: ColorManager.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.phone_android,
                  color: ColorManager.primary,
                  size: 20,
                ),
              ],
            ),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: ColorManager.grey.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: _validationError != null
                  ? ColorManager.error.withOpacity(0.5)
                  : ColorManager.grey.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: _validationError != null
                  ? ColorManager.error
                  : ColorManager.primary,
              width: 2,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: ColorManager.error, width: 2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: ColorManager.error, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          counterText: '', // Masquer le compteur
          filled: true,
          fillColor: Colors.white,
          errorText: _validationError,
          errorStyle: TextStyle(
            color: ColorManager.error,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          // Ajouter un suffixIcon pour effacer
          suffixIcon: _phoneController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.clear,
                    color: ColorManager.grey,
                    size: 20,
                  ),
                  onPressed: () {
                    _phoneController.clear();
                    setState(() {
                      _validationError = null;
                    });
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildCodeInput() {
    return SlideTransition(
      position: _slideAnimation,
      child: Column(
        children: [
          Text(
            'Code de vérification',
            style: TextStyle(
              fontSize: FontSize.s18,
              fontWeight: FontWeightManager.bold,
              color: ColorManager.darkGrey,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(6, (index) => _buildCodeField(index)),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _verifyCode,
              style: ElevatedButton.styleFrom(
                backgroundColor: ColorManager.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2)
                  : const Text(
                      'Vérifier le code',
                      style: TextStyle(
                        fontSize: FontSize.s16,
                        fontWeight: FontWeightManager.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeField(int index) {
    return Container(
      width: 45,
      height: 55,
      decoration: BoxDecoration(
        border: Border.all(
          color: _codeFocusNodes[index].hasFocus
              ? ColorManager.primary
              : ColorManager.grey.withOpacity(0.3),
          width: 2,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _codeControllers[index],
        focusNode: _codeFocusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeightManager.bold,
          color: ColorManager.darkGrey,
        ),
        decoration: const InputDecoration(
          border: InputBorder.none,
          counterText: '',
        ),
        onChanged: (value) => _onCodeChanged(index, value),
      ),
    );
  }

  Widget _buildErrorMessage() {
    if (_errorMessage == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ColorManager.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorManager.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: ColorManager.error, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: ColorManager.error,
                fontSize: FontSize.s14,
                fontWeight: FontWeightManager.medium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResendSection() {
    final smsAuthProvider = context.read<SMSAuthProvider>();
    final displayPhone =
        smsAuthProvider.formatPhoneForDisplay(_phoneNumber ?? '');

    return Column(
      children: [
        // Info du numéro
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ColorManager.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ColorManager.white.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.phone, color: ColorManager.white, size: 16),
              const SizedBox(width: 8),
              Text(
                '+224 $displayPhone',
                style: TextStyle(
                  color: ColorManager.white,
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (_resendCountdown > 0)
          Text(
            'Renvoyer le code dans ${_resendCountdown}s',
            style: TextStyle(
              color: ColorManager.white.withOpacity(0.7),
              fontSize: FontSize.s14,
            ),
          )
        else
          TextButton(
            onPressed: _isResending ? null : _resendCode,
            child: _isResending
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: ColorManager.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    'Renvoyer le code SMS',
                    style: TextStyle(
                      color: ColorManager.white,
                      fontSize: FontSize.s16,
                      fontWeight: FontWeightManager.bold,
                      decoration: TextDecoration.underline,
                    ),
                  ),
          ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: _goBackToPhone,
          child: Text(
            'Utiliser un autre numéro',
            style: TextStyle(
              color: ColorManager.white.withOpacity(0.8),
              fontSize: FontSize.s14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDebugInfo() {
    if (_phoneController.text.isEmpty) return SizedBox.shrink();

    return Consumer<SMSAuthProvider>(
      builder: (context, smsProvider, child) {
        final info = smsProvider.getPhoneNumberInfo(_phoneController.text);

        return Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🔍 Debug Info:',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              Text('Saisi: ${info['input']}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Text('Formaté: ${info['formatted']}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Text('Affiché: ${info['display']}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Text('API: ${info['normalized']}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              Text('Valide: ${info['isValid']}',
                  style: TextStyle(
                      color:
                          info['isValid'] == 'true' ? Colors.green : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSecurityFooter() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ColorManager.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorManager.white.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.security, color: ColorManager.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Votre numéro est protégé. Le code expire dans 10 minutes.',
              style: TextStyle(
                color: ColorManager.white.withOpacity(0.9),
                fontSize: FontSize.s12,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getPhoneHint() {
    final smsAuthProvider = context.read<SMSAuthProvider>();
    return smsAuthProvider.getPhonePlaceholder(_phoneController.text);
  }

  Widget _buildGeometricShapes() {
    return Stack(
      children: [
        Positioned(
          top: -80,
          right: -80,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: ColorManager.secondary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          top: 200,
          left: -60,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: ColorManager.white.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          bottom: 100,
          right: -40,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: ColorManager.secondary.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}
