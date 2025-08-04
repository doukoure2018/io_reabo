import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:io_reabo/models/signin_model.dart';
import 'package:io_reabo/models/user_model.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/presentation/views/loginpage/widget/ssm_signin_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/user_provider.dart';
import 'package:io_reabo/service/bio_authentication_service.dart';
import 'package:provider/provider.dart';

class SigninView extends StatefulWidget {
  static const String routeName = '/signin';

  const SigninView({super.key});

  @override
  _SigninViewState createState() => _SigninViewState();
}

class _SigninViewState extends State<SigninView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _codePinController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isLoading = false;
  bool _isBiometricLoading = false;
  String? _errorMessage;
  String? _validationError;

  // Service biométrique
  final BiometricAuthService _biometricService = BiometricAuthService();
  bool _isBiometricAvailable = false;
  bool _isBiometricEnabled = false;

  @override
  void initState() {
    super.initState();
    _setupTextControllerListener();
    _initializeBiometrics();
  }

  void _setupTextControllerListener() {
    _codePinController.addListener(() {
      if (_validationError != null && _codePinController.text.isNotEmpty) {
        setState(() {
          _validationError = null;
        });
      }
    });
  }

  Future<void> _initializeBiometrics() async {
    try {
      // Use Future.delayed to ensure context is ready
      await Future.delayed(Duration.zero);

      if (!mounted) return;

      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      final isAvailable = await _biometricService.isBiometricAvailable();
      final isEnabled = await authProvider.isBiometricEnabled();

      if (mounted) {
        setState(() {
          _isBiometricAvailable = isAvailable;
          _isBiometricEnabled = isEnabled;
        });
      }
    } catch (e) {
      print('Erreur lors de l\'initialisation biométrique: $e');
    }
  }

  @override
  void dispose() {
    _codePinController.dispose();
    super.dispose();
  }

  // Validation du formulaire
  bool _validateForm() {
    final contact = _codePinController.text.trim();

    if (contact.isEmpty) {
      setState(() {
        _validationError = 'Veuillez saisir votre contact.';
      });
      return false;
    }

    // ✅ AJUSTEZ selon votre format backend
    if (contact.length < 8) {
      setState(() {
        _validationError = 'Le contact doit contenir au moins 8 chiffres.';
      });
      return false;
    }

    return true;
  }

  Future<void> _submitForm() async {
    if (_isLoading) return;

    setState(() {
      _errorMessage = null;
      _validationError = null;
    });

    if (!_validateForm()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final contact = _codePinController.text.trim();

      print('🔍 Tentative de connexion pour: $contact');

      // TOUJOURS tenter la connexion avec vérification de session mobile
      final response = await authProvider.signinWithMobileSession(contact);

      print('📱 Réponse reçue: $response');

      if (response['success'] == true) {
        // Connexion réussie avec session valide
        print('✅ Connexion réussie - Navigation vers HomeView');

        // Mettre à jour UserProvider
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        await userProvider.fetchCurrentUser();

        if (mounted) {
          Navigator.pushReplacementNamed(context, HomeView.routeName);
        }
      } else if (response['requiresSmsVerification'] == true) {
        // Session expirée OU nouvel appareil = SMS OBLIGATOIRE
        print('⚠️ Vérification SMS requise: ${response['verificationReason']}');

        if (mounted) {
          // Sauvegarder le numéro pour pré-remplir
          await authProvider.storage.write(
            key: 'pending_phone_verification',
            value: contact,
          );

          // Message informatif selon la raison
          String message = '';
          IconData icon = Icons.security;
          Color color = ColorManager.secondary;

          switch (response['verificationReason']) {
            case 'new_device':
              message =
                  'Nouvel appareil détecté - Vérification SMS requise pour votre sécurité';
              icon = Icons.phone_android;
              color = Colors.orange;
              break;
            case 'session_expired':
              message = 'Session expirée - Vérification SMS requise';
              icon = Icons.timer_off;
              color = ColorManager.error;
              break;
            default:
              message = 'Vérification SMS requise pour continuer';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(icon, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text(message)),
                ],
              ),
              backgroundColor: color,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              duration: const Duration(seconds: 4),
            ),
          );

          // Rediriger vers SMS
          Navigator.pushNamed(context, SMSSigninView.routeName);
        }
      } else {
        // Erreur (numéro non enregistré ou autre)
        setState(() {
          _errorMessage =
              response['message'] ?? "Numéro non enregistré dans le système";
        });
      }
    } catch (e) {
      print('❌ Erreur: $e');
      setState(() {
        _errorMessage = "Une erreur s'est produite. Veuillez réessayer.";
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Authentification biométrique
  Future<void> _authenticateWithBiometrics() async {
    if (_isBiometricLoading) return;

    setState(() {
      _isBiometricLoading = true;
      _errorMessage = null;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final userProvider = context.read<UserProvider>();

      final storedContact =
          await authProvider.storage.read(key: 'biometric_contact');

      if (storedContact == null) {
        setState(() {
          _errorMessage = "Aucune donnée biométrique trouvée";
        });
        return;
      }

      final isAuthenticated = await _biometricService.authenticate(
        localizedReason: 'Utilisez votre empreinte pour vous connecter',
        biometricOnly: true,
      );

      if (isAuthenticated) {
        final response = await authProvider.signin(
          SigninForm(contact: storedContact),
        );

        if (response is User) {
          await userProvider.fetchCurrentUser();

          if (mounted) {
            Navigator.pushReplacementNamed(context, HomeView.routeName);
          }
        } else {
          setState(() {
            _errorMessage = "Échec de l'authentification biométrique";
          });
        }
      } else {
        setState(() {
          _errorMessage = "Authentification biométrique annulée";
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Erreur lors de l'authentification biométrique";
      });
    }

    if (mounted) {
      setState(() {
        _isBiometricLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightBlue, // Utilisation du fond bleu clair
      body: Stack(
        children: [
          _buildBackgroundDecoration(),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 60),
                    // Bouton de retour supprimé comme demandé
                    _buildHeader(),
                    const SizedBox(height: 50),
                    _buildLoginForm(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundDecoration() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ColorManager.lightBlue,
            ColorManager.white,
          ],
          stops: const [0.0, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Forme décorative en haut
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    ColorManager.secondary.withValues(alpha: 0.3),
                    ColorManager.secondary.withValues(alpha: 0.1),
                    Colors.transparent,
                  ],
                ),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Forme décorative à gauche
          Positioned(
            top: 200,
            left: -80,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    ColorManager.primary.withValues(alpha: 0.2),
                    ColorManager.primary.withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                ),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Petites formes décoratives
          Positioned(
            bottom: 150,
            right: 50,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: ColorManager.mediumBlue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bienvenue !',
          style: TextStyle(
            color: ColorManager.darkPrimary,
            fontSize: 36,
            fontFamily: FontConstants.fontFamily,
            fontWeight: FontWeightManager.bold,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Connectez-vous pour accéder à vos services',
          style: TextStyle(
            color: ColorManager.darkGrey,
            fontSize: FontSize.s16,
            fontFamily: FontConstants.fontFamily,
            fontWeight: FontWeightManager.regular,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          _buildInputSection(),
          const SizedBox(height: 10),
          _buildValidationError(),
          _buildGeneralError(),
          const SizedBox(height: 30),
          if (_isBiometricAvailable && _isBiometricEnabled) ...[
            _buildDivider(),
            const SizedBox(height: 30),
            _buildBiometricButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Container(
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ColorManager.primary.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          _buildInputField(),
          _buildSubmitButton(),
        ],
      ),
    );
  }

  Widget _buildInputField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: TextFormField(
        controller: _codePinController,
        obscureText: !_isPasswordVisible,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submitForm(),
        style: TextStyle(
          color: ColorManager.darkPrimary,
          fontSize: FontSize.s16,
          fontWeight: FontWeightManager.medium,
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(15),
        ],
        decoration: InputDecoration(
          hintText: 'Entrez votre numéro de téléphone',
          hintStyle: TextStyle(
            color: ColorManager.grey,
            fontSize: FontSize.s15,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          prefixIcon: Container(
            margin: const EdgeInsets.only(right: 12),
            child: Icon(
              Icons.phone_android,
              color: ColorManager.primary,
              size: 24,
            ),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
              color: ColorManager.grey,
              size: 20,
            ),
            onPressed: () {
              setState(() {
                _isPasswordVisible = !_isPasswordVisible;
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      height: 56,
      margin: const EdgeInsets.all(16),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitForm,
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorManager.primary,
          foregroundColor: ColorManager.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: ColorManager.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Se connecter',
                    style: TextStyle(
                      fontSize: FontSize.s16,
                      fontWeight: FontWeightManager.semiBold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildValidationError() {
    if (_validationError == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ColorManager.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: ColorManager.error,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _validationError!,
              style: TextStyle(
                color: ColorManager.error,
                fontSize: FontSize.s13,
                fontFamily: FontConstants.fontFamily,
                fontWeight: FontWeightManager.medium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralError() {
    if (_errorMessage == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ColorManager.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ColorManager.error.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: ColorManager.error,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: ColorManager.error,
                fontSize: FontSize.s14,
                fontFamily: FontConstants.fontFamily,
                fontWeight: FontWeightManager.medium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  ColorManager.grey.withValues(alpha: 0.3),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'OU',
            style: TextStyle(
              color: ColorManager.grey,
              fontSize: FontSize.s14,
              fontFamily: FontConstants.fontFamily,
              fontWeight: FontWeightManager.medium,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ColorManager.grey.withValues(alpha: 0.3),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBiometricButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ColorManager.secondary,
            ColorManager.mediumBlue,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ColorManager.secondary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isBiometricLoading ? null : _authenticateWithBiometrics,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: _isBiometricLoading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: ColorManager.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.fingerprint,
                        color: ColorManager.white,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Connexion biométrique',
                        style: TextStyle(
                          color: ColorManager.white,
                          fontSize: FontSize.s16,
                          fontFamily: FontConstants.fontFamily,
                          fontWeight: FontWeightManager.semiBold,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
