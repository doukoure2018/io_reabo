// splash_view.dart - Version corrigée

import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/styles_manager.dart';
import 'package:io_reabo/presentation/views/firstScreen/first_screen.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:io_reabo/presentation/views/loginpage/widget/ssm_signin_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';
import 'package:io_reabo/providers/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashView extends StatefulWidget {
  static const String routeName = '/';

  const SplashView({super.key});

  @override
  _SplashViewState createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _fadeController;
  late AnimationController _textSlideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    // Animations...
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    _textSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: const Offset(0, 0),
    ).animate(
        CurvedAnimation(parent: _textSlideController, curve: Curves.easeOut));

    _fadeController.forward();
    _textSlideController.forward();

    // Redirection après 3 secondes
    Future.delayed(const Duration(milliseconds: 3000), () {
      _handleRedirection();
    });
  }

  Future<void> _handleRedirection() async {
    if (!mounted) return;

    try {
      print('\n🚀 === GESTION REDIRECTION SPLASH ===');

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final smsAuthProvider =
          Provider.of<SMSAuthProvider>(context, listen: false);
      final prefs = await SharedPreferences.getInstance();

      // Attendre l'initialisation des providers
      await _waitForProvidersInit(authProvider, smsAuthProvider);

      // 1. CAS 1: Utilisateur déjà connecté avec session valide
      if (authProvider.isLogged || smsAuthProvider.isLogged) {
        print('✅ Utilisateur connecté - Redirection vers HomeView');
        if (mounted) {
          Navigator.pushReplacementNamed(context, HomeView.routeName);
        }
        return;
      }

      // 2. CAS 2: Vérifier si on a des données utilisateur stockées
      final storedPhone = await authProvider.storage.read(key: 'phone') ??
          await authProvider.storage.read(key: 'current_phone');
      final hasSeenApp = prefs.getBool('has_seen_app') ?? false;
      final lastLoginMethod =
          await authProvider.storage.read(key: 'last_login_method');

      print('📱 Données trouvées:');
      print('  - Phone stocké: ${storedPhone != null}');
      print('  - A déjà utilisé l\'app: $hasSeenApp');
      print('  - Dernière méthode: $lastLoginMethod');

      // 3. CAS 3: Utilisateur avec numéro stocké (a déjà utilisé l'app)
      if (storedPhone != null) {
        print('📱 Numéro trouvé - Tentative de reconnexion automatique...');

        // Essayer la reconnexion automatique
        final reconnectResult =
            await _attemptAutoReconnect(authProvider, storedPhone);

        if (reconnectResult['success'] == true) {
          // Reconnexion réussie
          print('✅ Reconnexion automatique réussie');
          if (mounted) {
            Navigator.pushReplacementNamed(context, HomeView.routeName);
          }
          return;
        } else if (reconnectResult['requiresSmsVerification'] == true) {
          // Session expirée, besoin de SMS
          print('📱 Session expirée - Redirection vers connexion classique');

          // Sauvegarder le numéro pour pré-remplir
          await authProvider.storage
              .write(key: 'pending_phone_verification', value: storedPhone);

          // Aller directement à l'écran de connexion classique
          if (mounted) {
            Navigator.pushReplacementNamed(context, SigninView.routeName);
          }
          return;
        }

        // Si échec mais on a un numéro, aller à SigninView
        print('📱 Redirection vers connexion avec numéro pré-rempli');
        if (mounted) {
          Navigator.pushReplacementNamed(context, SigninView.routeName);
        }
        return;
      }

      // 4. CAS 4: Vérifier si c'est vraiment la première utilisation
      if (!hasSeenApp) {
        print('🆕 Première utilisation - Affichage FirstScreen');

        // Marquer comme vu
        await prefs.setBool('has_seen_app', true);

        if (mounted) {
          Navigator.pushReplacementNamed(context, FirstScreenView.routeName);
        }
        return;
      }

      // 5. CAS 5: Utilisateur a déjà vu l'app mais pas de données
      print('🔄 Utilisateur connu sans données - Redirection vers connexion');

      // Décider selon la dernière méthode utilisée
      if (lastLoginMethod == 'sms' || lastLoginMethod == 'mobile_session') {
        // Préférence SMS
        if (mounted) {
          Navigator.pushReplacementNamed(context, SMSSigninView.routeName);
        }
      } else {
        // Par défaut, connexion classique
        if (mounted) {
          Navigator.pushReplacementNamed(context, SigninView.routeName);
        }
      }
    } catch (e) {
      print('❌ Erreur lors de la redirection: $e');
      // En cas d'erreur, aller vers SigninView par défaut
      if (mounted) {
        Navigator.pushReplacementNamed(context, SigninView.routeName);
      }
    }
  }

  Future<void> _waitForProvidersInit(
      AuthProvider authProvider, SMSAuthProvider smsAuthProvider) async {
    // Attendre max 2 secondes pour l'initialisation
    int attempts = 0;
    while (attempts < 20) {
      if (authProvider.isLogged || smsAuthProvider.isLogged) {
        break;
      }
      await Future.delayed(const Duration(milliseconds: 100));
      attempts++;
    }
  }

  Future<Map<String, dynamic>> _attemptAutoReconnect(
      AuthProvider authProvider, String storedPhone) async {
    try {
      // Vérifier d'abord si on a une session mobile valide localement
      final hasValidSession = await authProvider.hasMobileSession();

      if (!hasValidSession) {
        print('❌ Pas de session mobile valide localement');
        return {'success': false, 'requiresSmsVerification': true};
      }

      // Tenter la connexion
      final response = await authProvider.signinWithMobileSession(storedPhone);

      if (response['success'] == true) {
        // Synchroniser les providers
        final smsAuthProvider =
            Provider.of<SMSAuthProvider>(context, listen: false);
        if (!smsAuthProvider.isLogged && authProvider.isLogged) {
          await smsAuthProvider.syncWithAuthProvider();
        }

        // Mettre à jour UserProvider
        try {
          final userProvider =
              Provider.of<UserProvider>(context, listen: false);
          await userProvider.fetchCurrentUser();
        } catch (e) {
          print('⚠️ Erreur UserProvider: $e');
        }

        return {'success': true};
      }

      return response;
    } catch (e) {
      print('❌ Erreur reconnexion: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _fadeController.dispose();
    _textSlideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Le build reste identique...
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [ColorManager.primary, ColorManager.darkPrimary],
            ),
          ),
          alignment: Alignment.center,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo animé
                RotationTransition(
                  turns: _rotationController,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ColorManager.white,
                      boxShadow: [
                        BoxShadow(
                          color: ColorManager.secondary.withOpacity(0.6),
                          blurRadius: 15,
                          spreadRadius: 3,
                        ),
                      ],
                      border:
                          Border.all(width: 4, color: ColorManager.secondary),
                      image: const DecorationImage(
                        image: AssetImage('assets/images/small.png'),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // Indicateur de progression
                SizedBox(
                  width: 60,
                  height: 60,
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(ColorManager.secondary),
                    strokeWidth: 3,
                  ),
                ),

                const SizedBox(height: 20),

                // Texte animé
                SlideTransition(
                  position: _slideAnimation,
                  child: Text(
                    "Chargement...",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: ColorManager.white,
                      letterSpacing: 1.5,
                      fontFamily: "Lexend",
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Info version
                Opacity(
                  opacity: 0.7,
                  child: Column(
                    children: [
                      Text(
                        "v1.0.0",
                        style: getRegularStyle(
                          color: ColorManager.white,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock,
                            color: ColorManager.white.withOpacity(0.7),
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Session Mobile Sécurisée",
                            style: getRegularStyle(
                              color: ColorManager.white.withOpacity(0.7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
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
