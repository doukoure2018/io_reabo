import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:io_reabo/presentation/views/loginpage/widget/ssm_signin_view.dart';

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
  bool _showComparison = false;

  @override
  void initState() {
    super.initState();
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

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ColorManager.darkPrimary,
              ColorManager.primary,
              ColorManager.primary.withValues(alpha: 0.8),
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Motif d'arrière-plan animé
            _buildBackgroundPattern(),

            // Contenu principal
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),

                      // Logo avec animation
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: _buildEnhancedLogo(),
                        ),
                      ),

                      const SizedBox(height: 60),

                      // Boutons de connexion avec animation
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

                      const SizedBox(height: 24),

                      // Bouton de comparaison
                      FadeTransition(
                        opacity: _slideAnimation,
                        child: _buildComparisonToggle(),
                      ),

                      const SizedBox(height: 32),

                      // Footer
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
                        color: ColorManager.secondary.withValues(
                          alpha:
                              0.1 + (index * 0.05) * _animationController.value,
                        ),
                        width: 2,
                      ),
                    ),
                  );
                },
              );
            }),

            // Logo principal avec effet glassmorphism
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    ColorManager.white.withValues(alpha: 0.2),
                    ColorManager.white.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: ColorManager.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: ColorManager.secondary.withValues(alpha: 0.3),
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

            // Badge de sécurité avec pulsation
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
                            color: Colors.green.withValues(alpha: 0.5),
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

        // Badge de sécurité amélioré
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                ColorManager.secondary.withValues(alpha: 0.2),
                ColorManager.secondary.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: ColorManager.secondary.withValues(alpha: 0.4),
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
                      color: Colors.greenAccent.withValues(alpha: 0.8),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Double authentification disponible',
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

  Widget _buildLoginSection(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.1, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: _showComparison
          ? _buildComparisonView()
          : _buildLoginButtons(context),
    );
  }

  Widget _buildLoginButtons(BuildContext context) {
    return Column(
      key: const ValueKey('buttons'),
      children: [
        // SMS - Méthode sécurisée
        _buildPrimaryLoginButton(
          context: context,
          title: 'Connexion Sécurisée SMS',
          subtitle: 'Session 10 jours • Haute sécurité',
          icon: Icons.security_rounded,
          benefits: [
            'Pas de mot de passe à retenir',
            'Protection maximale',
            'Connexion rapide 10 jours',
          ],
          onTap: () => Navigator.pushNamed(context, SMSSigninView.routeName),
          isRecommended: true,
        ),

        const SizedBox(height: 16),

        // Contact - Méthode rapide
        _buildSecondaryLoginButton(
          context: context,
          title: 'Connexion Rapide',
          subtitle: 'Session 24h • Accès limité',
          icon: Icons.flash_on_rounded,
          benefits: [
            'Connexion immédiate',
            'Idéal pour consultation',
            'Pas de SMS requis',
          ],
          onTap: () => Navigator.pushNamed(context, SigninView.routeName),
        ),
      ],
    );
  }

  Widget _buildComparisonView() {
    return Container(
      key: const ValueKey('comparison'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ColorManager.white.withValues(alpha: 0.15),
            ColorManager.white.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: ColorManager.white.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: ColorManager.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [
                ColorManager.white,
                ColorManager.secondary,
              ],
            ).createShader(bounds),
            child: Text(
              'Comparaison des méthodes',
              style: TextStyle(
                color: ColorManager.white,
                fontSize: FontSize.s20,
                fontWeight: FontWeightManager.bold,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildComparisonRow('Durée session', '24 heures', '10 jours'),
          _buildComparisonRow('Sécurité', 'Standard', 'Maximale'),
          _buildComparisonRow('Vérification', 'Contact seul', 'SMS + Contact'),
          _buildComparisonRow(
              'Actions sensibles', 'Limitées', 'Toutes autorisées'),
          _buildComparisonRow('Idéal pour', 'Consultation', 'Usage complet'),
        ],
      ),
    );
  }

  Widget _buildComparisonRow(String feature, String classic, String sms) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              feature,
              style: TextStyle(
                color: ColorManager.white.withValues(alpha: 0.9),
                fontSize: FontSize.s14,
                fontWeight: FontWeightManager.medium,
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              decoration: BoxDecoration(
                color: ColorManager.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ColorManager.white.withValues(alpha: 0.2),
                  width: 0.5,
                ),
              ),
              child: Text(
                classic,
                style: TextStyle(
                  color: ColorManager.white.withValues(alpha: 0.7),
                  fontSize: FontSize.s12,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    ColorManager.secondary.withValues(alpha: 0.3),
                    ColorManager.secondary.withValues(alpha: 0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ColorManager.secondary.withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
              child: Text(
                sms,
                style: TextStyle(
                  color: ColorManager.white,
                  fontSize: FontSize.s12,
                  fontWeight: FontWeightManager.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonToggle() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showComparison = !_showComparison;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              ColorManager.white.withValues(alpha: 0.1),
              ColorManager.white.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: ColorManager.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedRotation(
              duration: const Duration(milliseconds: 300),
              turns: _showComparison ? 0.5 : 0,
              child: Icon(
                _showComparison
                    ? Icons.close_rounded
                    : Icons.info_outline_rounded,
                color: ColorManager.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _showComparison
                  ? 'Masquer la comparaison'
                  : 'Pourquoi 2 méthodes ?',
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
    );
  }

  Widget _buildPrimaryLoginButton({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<String> benefits,
    required VoidCallback onTap,
    bool isRecommended = false,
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
            border: isRecommended
                ? Border.all(
                    color: ColorManager.secondary,
                    width: 2,
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: ColorManager.primary.withValues(alpha: 0.1),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
              if (isRecommended)
                BoxShadow(
                  color: ColorManager.secondary.withValues(alpha: 0.2),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isRecommended
                                ? [
                                    ColorManager.secondary,
                                    ColorManager.mediumBlue
                                  ]
                                : [
                                    ColorManager.primary,
                                    ColorManager.darkPrimary
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: (isRecommended
                                      ? ColorManager.secondary
                                      : ColorManager.primary)
                                  .withValues(alpha: 0.3),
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
                  const SizedBox(height: 20),
                  // Liste des avantages avec style amélioré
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
                                    ColorManager.secondary
                                        .withValues(alpha: 0.8),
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
                            Text(
                              benefit,
                              style: TextStyle(
                                fontSize: FontSize.s14,
                                color: ColorManager.darkGrey,
                                fontWeight: FontWeightManager.medium,
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
              // Badge recommandé amélioré
              if (isRecommended)
                Positioned(
                  top: -12,
                  right: -12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                          color: ColorManager.secondary.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'RECOMMANDÉ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: FontSize.s11,
                            fontWeight: FontWeightManager.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // Flèche
              Positioned(
                right: 20,
                bottom: 20,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: (isRecommended
                            ? ColorManager.secondary
                            : ColorManager.primary)
                        .withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: isRecommended
                        ? ColorManager.secondary
                        : ColorManager.primary,
                    size: 18,
                  ),
                ),
              ),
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
    required List<String> benefits,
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
                ColorManager.white.withValues(alpha: 0.12),
                ColorManager.white.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: ColorManager.white.withValues(alpha: 0.3),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: ColorManager.black.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          ColorManager.white.withValues(alpha: 0.2),
                          ColorManager.white.withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ColorManager.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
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
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: FontSize.s13,
                            color: ColorManager.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: ColorManager.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: ColorManager.white.withValues(alpha: 0.8),
                      size: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Avantages en ligne avec style amélioré
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: ColorManager.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: benefits
                      .map((benefit) => Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: ColorManager.secondary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    benefit,
                                    style: TextStyle(
                                      fontSize: FontSize.s11,
                                      color: ColorManager.white
                                          .withValues(alpha: 0.9),
                                      fontWeight: FontWeightManager.medium,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedFooter() {
    return Column(
      children: [
        // Indicateur de sécurité avec animation
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.green.withValues(alpha: 0.2),
                    Colors.greenAccent.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: Colors.greenAccent.withValues(alpha: 0.4),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.greenAccent.withValues(
                      alpha: 0.2 * _animationController.value,
                    ),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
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
                          color: Colors.greenAccent.withValues(alpha: 0.8),
                          blurRadius: 10,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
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
            );
          },
        ),

        const SizedBox(height: 20),

        // Liens légaux avec style amélioré
        Text(
          'En vous connectant, vous acceptez nos',
          style: TextStyle(
            color: ColorManager.white.withValues(alpha: 0.7),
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

        // Version et copyright
        Text(
          '© 2025 IO Reabo',
          style: TextStyle(
            color: ColorManager.white.withValues(alpha: 0.5),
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
          color: ColorManager.white.withValues(alpha: 0.4),
          fontSize: FontSize.s12,
        ),
      ),
    );
  }
}

// Custom painter pour le motif d'arrière-plan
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

    // Cercles animés
    for (int i = 0; i < 5; i++) {
      final offset = Offset(
        size.width * (0.1 + i * 0.2),
        size.height * (0.1 + i * 0.15) + (animation * 50),
      );

      paint.color = secondaryColor.withValues(alpha: 0.05 * (1 - animation));
      canvas.drawCircle(offset, 80 + (i * 20), paint);
    }

    // Lignes diagonales
    paint.style = PaintingStyle.stroke;
    paint.color = primaryColor.withValues(alpha: 0.03);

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
