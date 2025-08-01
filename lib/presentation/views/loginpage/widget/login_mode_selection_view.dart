import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:io_reabo/presentation/views/loginpage/widget/ssm_signin_view.dart';

class LoginModeSelectionView extends StatelessWidget {
  static const String routeName = '/login-mode-selection';

  const LoginModeSelectionView({super.key});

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
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 60),
                _buildBackButton(context),
                const SizedBox(height: 40),
                _buildHeader(),
                const SizedBox(height: 60),
                _buildLoginOptions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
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
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Comment voulez-vous vous connecter ?',
          style: TextStyle(
            color: ColorManager.white,
            fontSize: 28,
            fontFamily: FontConstants.fontFamily,
            fontWeight: FontWeightManager.bold,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Choisissez votre méthode de connexion préférée',
          style: TextStyle(
            color: ColorManager.white.withOpacity(0.8),
            fontSize: FontSize.s16,
            fontFamily: FontConstants.fontFamily,
            fontWeight: FontWeightManager.regular,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginOptions(BuildContext context) {
    return Column(
      children: [
        _buildLoginOption(
          context: context,
          icon: Icons.sms,
          title: 'Connexion SMS',
          subtitle: 'Sécurisée par code de vérification',
          isRecommended: true,
          onTap: () => Navigator.pushNamed(context, SMSSigninView.routeName),
        ),
        const SizedBox(height: 20),
        _buildLoginOption(
          context: context,
          icon: Icons.phone,
          title: 'Connexion Contact',
          subtitle: 'Connexion rapide avec votre contact',
          isRecommended: false,
          onTap: () => Navigator.pushNamed(context, SigninView.routeName),
        ),
      ],
    );
  }

  Widget _buildLoginOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isRecommended,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ColorManager.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(16),
          border: isRecommended
              ? Border.all(color: ColorManager.secondary, width: 2)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: ColorManager.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: ColorManager.primary,
                    size: 28,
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
                          fontSize: FontSize.s18,
                          fontWeight: FontWeightManager.bold,
                          color: ColorManager.darkGrey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: FontSize.s14,
                          color: ColorManager.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: ColorManager.grey,
                  size: 16,
                ),
              ],
            ),
            if (isRecommended)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: ColorManager.secondary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Recommandé',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: FontSize.s10,
                      fontWeight: FontWeightManager.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
