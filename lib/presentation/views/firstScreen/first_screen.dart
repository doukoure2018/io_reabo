// first_screen.dart
import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/loginpage/widget/ssm_signin_view.dart';
import 'package:provider/provider.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';

class FirstScreenView extends StatefulWidget {
  static const String routeName = '/first-screen';

  const FirstScreenView({super.key});

  @override
  State<FirstScreenView> createState() => _FirstScreenViewState();
}

class _FirstScreenViewState extends State<FirstScreenView>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _slideAnimation;

  bool _isCheckingSession = true;
  bool _hasActiveSession = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _checkUserSession();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 0.7, curve: Curves.elasticOut),
    );

    _slideAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.4, 1.0, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
  }

  Future<void> _checkUserSession() async {
    try {
      final authProvider = context.read<AuthProvider>();

      // Vérifier s'il y a un numéro de téléphone stocké
      final storedPhone = await authProvider.storage.read(key: 'phone');

      if (storedPhone != null) {
        // Vérifier si une session mobile est active
        final sessionInfo = await authProvider.getMobileSessionInfo();

        setState(() {
          _hasActiveSession =
              sessionInfo != null && sessionInfo['active'] == true;
          _isCheckingSession = false;
        });
      } else {
        setState(() {
          _hasActiveSession = false;
          _isCheckingSession = false;
        });
      }
    } catch (e) {
      print('Erreur vérification session: $e');
      setState(() {
        _hasActiveSession = false;
        _isCheckingSession = false;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                ColorManager.darkPrimary,
                ColorManager.primary,
                ColorManager.primary.withOpacity(0.8),
              ],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ColorManager.darkPrimary,
              ColorManager.primary,
              ColorManager.primary.withOpacity(0.8),
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
        child: Stack(
          children: [
            _buildBackgroundPattern(),
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: _buildEnhancedLogo(),
                        ),
                      ),
                      const SizedBox(height: 60),
                      SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 1),
                          end: Offset.zero,
                        ).animate(_slideAnimation),
                        child: FadeTransition(
                          opacity: _slideAnimation,
                          child: _buildLoginSection(context),
                        ),
                      ),
                      const SizedBox(height: 32),
                      FadeTransition(
                        opacity: _slideAnimation,
                        child: _buildEnhancedFooter(),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginSection(BuildContext context) {
    // Si l'utilisateur a une session active, afficher la connexion rapide
    if (_hasActiveSession) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.green.withOpacity(0.4),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Session mobile active',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: FontSize.s14,
                      fontWeight: FontWeightManager.medium,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildQuickLoginButton(context),
        ],
      );
    }

    // Sinon, afficher uniquement la connexion SMS
    return _buildSMSLoginButton(context);
  }

  Widget _buildSMSLoginButton(BuildContext context) {
    return _buildPrimaryLoginButton(
      context: context,
      title: 'Se connecter',
      subtitle: 'Authentification sécurisée par SMS',
      icon: Icons.security_rounded,
      benefits: [
        'Connexion ultra-sécurisée',
        'Session valide 10 jours',
        'Pas de mot de passe à retenir',
      ],
      onTap: () => Navigator.pushNamed(context, SMSSigninView.routeName),
      isFirstTime: true,
    );
  }

  Widget _buildQuickLoginButton(BuildContext context) {
    return Column(
      children: [
        _buildSecondaryLoginButton(
          context: context,
          title: 'Connexion Rapide',
          subtitle: 'Utilisez votre numéro de téléphone',
          icon: Icons.flash_on_rounded,
          onTap: () => Navigator.pushNamed(context, SigninView.routeName),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () =>
              Navigator.pushNamed(context, SMSSigninView.routeName),
          child: Text(
            'Utiliser une nouvelle authentification SMS',
            style: TextStyle(
              color: ColorManager.secondary,
              fontSize: FontSize.s14,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryLoginButton({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<String> benefits,
    required VoidCallback onTap,
    bool isFirstTime = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                ColorManager.white,
                ColorManager.lightBlue,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: ColorManager.secondary,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: ColorManager.primary.withOpacity(0.1),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: ColorManager.secondary.withOpacity(0.2),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          ColorManager.secondary,
                          ColorManager.mediumBlue
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: ColorManager.secondary.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: FontSize.s18,
                            fontWeight: FontWeightManager.bold,
                            color: ColorManager.darkPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: FontSize.s14,
                            color: ColorManager.grey,
                            fontWeight: FontWeightManager.medium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isFirstTime) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ColorManager.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: ColorManager.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Première connexion requise par SMS',
                          style: TextStyle(
                            color: ColorManager.primary,
                            fontSize: FontSize.s13,
                            fontWeight: FontWeightManager.medium,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ...benefits.map((benefit) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                ColorManager.secondary.withOpacity(0.8),
                                ColorManager.mediumBlue,
                              ],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            benefit,
                            style: TextStyle(
                              fontSize: FontSize.s14,
                              color: ColorManager.darkGrey,
                              fontWeight: FontWeightManager.medium,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryLoginButton({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                ColorManager.white.withOpacity(0.12),
                ColorManager.white.withOpacity(0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: ColorManager.white.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ColorManager.white.withOpacity(0.2),
                      ColorManager.white.withOpacity(0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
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
                      title,
                      style: TextStyle(
                        fontSize: FontSize.s16,
                        fontWeight: FontWeightManager.semiBold,
                        color: ColorManager.white,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: FontSize.s13,
                        color: ColorManager.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: ColorManager.white.withOpacity(0.8),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedLogo() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // Cercles concentriques animés
            ...List.generate(3, (index) {
              return AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Container(
                    width: 140 + (index * 30.0),
                    height: 140 + (index * 30.0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ColorManager.secondary.withOpacity(
                          0.1 + (index * 0.05) * _animationController.value,
                        ),
                        width: 2,
                      ),
                    ),
                  );
                },
              );
            }),

            // Logo principal
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    ColorManager.white.withOpacity(0.2),
                    ColorManager.white.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: ColorManager.white.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: ColorManager.secondary.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.tv_rounded,
                  size: 60,
                  color: ColorManager.white,
                ),
              ),
            ),

            // Badge de sécurité
            Positioned(
              right: -5,
              top: -5,
              child: AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: 1.0 + (0.1 * _animationController.value),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF4CAF50),
                            Color(0xFF8BC34A),
                          ],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.5),
                            blurRadius: 15,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.verified_user,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 32),

        // Titre avec effet de brillance
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [
              ColorManager.white,
              ColorManager.secondary,
              ColorManager.white,
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: Text(
            'IO Reabo',
            style: TextStyle(
              color: ColorManager.white,
              fontSize: 36,
              fontFamily: FontConstants.fontFamily,
              fontWeight: FontWeightManager.bold,
              letterSpacing: 1.5,
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Badge de sécurité
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                ColorManager.secondary.withOpacity(0.2),
                ColorManager.secondary.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: ColorManager.secondary.withOpacity(0.4),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.greenAccent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.greenAccent.withOpacity(0.8),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Authentification SMS sécurisée',
                style: TextStyle(
                  color: ColorManager.white,
                  fontSize: FontSize.s13,
                  fontFamily: FontConstants.fontFamily,
                  fontWeight: FontWeightManager.medium,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedFooter() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.green.withOpacity(0.2),
                Colors.greenAccent.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: Colors.greenAccent.withOpacity(0.4),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_rounded,
                color: Colors.greenAccent,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Connexion sécurisée SSL',
                style: TextStyle(
                  color: Colors.greenAccent.shade100,
                  fontSize: FontSize.s12,
                  fontWeight: FontWeightManager.semiBold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'En vous connectant, vous acceptez nos',
          style: TextStyle(
            color: ColorManager.white.withOpacity(0.7),
            fontSize: FontSize.s12,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildFooterLink('Conditions', () {}),
            _buildFooterDot(),
            _buildFooterLink('Confidentialité', () {}),
            _buildFooterDot(),
            _buildFooterLink('Aide', () {}),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          '© 2025 IO Reabo',
          style: TextStyle(
            color: ColorManager.white.withOpacity(0.5),
            fontSize: FontSize.s11,
          ),
        ),
      ],
    );
  }

  Widget _buildFooterLink(String text, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            text,
            style: TextStyle(
              color: ColorManager.secondary,
              fontSize: FontSize.s12,
              fontWeight: FontWeightManager.medium,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooterDot() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        '•',
        style: TextStyle(
          color: ColorManager.white.withOpacity(0.4),
          fontSize: FontSize.s12,
        ),
      ),
    );
  }

  Widget _buildBackgroundPattern() {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return CustomPaint(
            painter: BackgroundPatternPainter(
              animation: _animationController.value,
              primaryColor: ColorManager.primary,
              secondaryColor: ColorManager.secondary,
            ),
          );
        },
      ),
    );
  }
}

// BackgroundPatternPainter reste le même
class BackgroundPatternPainter extends CustomPainter {
  final double animation;
  final Color primaryColor;
  final Color secondaryColor;

  BackgroundPatternPainter({
    required this.animation,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 2;

    for (int i = 0; i < 5; i++) {
      final offset = Offset(
        size.width * (0.1 + i * 0.2),
        size.height * (0.1 + i * 0.15) + (animation * 50),
      );

      paint.color = secondaryColor.withOpacity(0.05 * (1 - animation));
      canvas.drawCircle(offset, 80 + (i * 20), paint);
    }

    paint.style = PaintingStyle.stroke;
    paint.color = primaryColor.withOpacity(0.03);

    for (int i = 0; i < 10; i++) {
      final path = Path()
        ..moveTo(0, size.height * (i * 0.1))
        ..lineTo(size.width * animation, size.height * (i * 0.1 + 0.1));

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
