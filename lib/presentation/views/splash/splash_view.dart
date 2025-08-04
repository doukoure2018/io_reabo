// splash_view.dart - Version optimisée pour la logique SMS obligatoire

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

    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    // Attendre un peu pour l'animation du splash
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    final smsAuthProvider = context.read<SMSAuthProvider>();

    // Vérifier l'état de connexion
    bool isAuthenticated = authProvider.isLogged || smsAuthProvider.isLogged;

    if (isAuthenticated) {
      // Vérifier que la session est toujours valide
      bool hasValidSession = await authProvider.hasMobileSession();

      if (hasValidSession) {
        // Naviguer vers la page d'accueil
        if (mounted) {
          Navigator.pushReplacementNamed(context, HomeView.routeName);
        }
      } else {
        // Session expirée, retour à la connexion
        if (mounted) {
          Navigator.pushReplacementNamed(context, FirstScreenView.routeName);
        }
      }
    } else {
      // Pas connecté, aller à la page de première connexion
      if (mounted) {
        Navigator.pushReplacementNamed(context, FirstScreenView.routeName);
      }
    }
  }

  Future<void> _handleRedirection() async {
    if (!mounted) return;

    try {
      print('\n🚀 === GESTION REDIRECTION SPLASH ===');

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final smsAuthProvider =
          Provider.of<SMSAuthProvider>(context, listen: false);
      final prefs = await SharedPreferences.getInstance();

      // Attendre l'initialisation des providers (max 2 secondes)
      await _waitForProvidersInit(authProvider, smsAuthProvider);

      // 1️⃣ Utilisateur connecté avec session valide
      if (authProvider.isLogged || smsAuthProvider.isLogged) {
        print('✅ Utilisateur connecté - Vérification session mobile...');

        // Vérifier que la session mobile est toujours valide
        final hasValidSession = await authProvider.hasMobileSession();

        if (hasValidSession) {
          print('✅ Session mobile valide - Redirection HomeView');

          // Mettre à jour UserProvider
          try {
            final userProvider =
                Provider.of<UserProvider>(context, listen: false);
            await userProvider.fetchCurrentUser();
          } catch (e) {
            print('⚠️ Erreur UserProvider: $e');
          }

          if (mounted) {
            Navigator.pushReplacementNamed(context, HomeView.routeName);
          }
          return;
        } else {
          print('⏰ Session mobile expirée - Déconnexion');
          await authProvider.signout();
          await smsAuthProvider.signout();
        }
      }

      // 2️⃣ Vérifier si première utilisation
      final hasUsedApp = prefs.getBool('has_used_app') ?? false;

      if (!hasUsedApp) {
        print('🆕 Première utilisation - Affichage FirstScreen');
        await prefs.setBool('has_used_app', true);

        if (mounted) {
          Navigator.pushReplacementNamed(context, FirstScreenView.routeName);
        }
        return;
      }

      // 3️⃣ Utilisateur connu - Vérifier s'il a un numéro stocké
      final storedPhone = await authProvider.storage.read(key: 'phone') ??
          await authProvider.storage.read(key: 'current_phone');

      if (storedPhone != null && storedPhone.isNotEmpty) {
        print('📱 Utilisateur connu: $storedPhone');

        // Vérifier l'état de la session
        final sessionInfo = await authProvider.getMobileSessionInfo();

        if (sessionInfo != null && sessionInfo['active'] == true) {
          print(
              '📅 Session active - ${sessionInfo['daysRemaining']} jours restants');

          // Tentative de reconnexion automatique
          final reconnectResult =
              await authProvider.signinWithMobileSession(storedPhone);

          if (reconnectResult['success'] == true) {
            print('✅ Reconnexion automatique réussie');

            // Mettre à jour UserProvider
            try {
              final userProvider =
                  Provider.of<UserProvider>(context, listen: false);
              await userProvider.fetchCurrentUser();
            } catch (e) {
              print('⚠️ Erreur UserProvider: $e');
            }

            if (mounted) {
              Navigator.pushReplacementNamed(context, HomeView.routeName);
            }
            return;
          }
        }

        // Session expirée ou échec reconnexion = SMS obligatoire
        print('🔄 Redirection vers vérification SMS');

        // Sauvegarder le numéro pour pré-remplir
        await authProvider.storage
            .write(key: 'pending_phone_verification', value: storedPhone);

        if (mounted) {
          Navigator.pushReplacementNamed(context, SMSSigninView.routeName);
        }
        return;
      }

      // 4️⃣ Aucune donnée utilisateur - Afficher SigninView
      print('❓ Aucune donnée utilisateur - Redirection SigninView');

      if (mounted) {
        Navigator.pushReplacementNamed(context, SigninView.routeName);
      }
    } catch (e, stackTrace) {
      print('❌ Erreur redirection: $e');
      print('📍 Stack: $stackTrace');

      // En cas d'erreur, aller vers SigninView
      if (mounted) {
        Navigator.pushReplacementNamed(context, SigninView.routeName);
      }
    }
  }

  Future<void> _waitForProvidersInit(
      AuthProvider authProvider, SMSAuthProvider smsAuthProvider) async {
    // Attendre max 2 secondes pour l'initialisation
    int attempts = 0;
    const maxAttempts = 20;
    const delayMs = 100;

    print('⏳ Attente initialisation des providers...');

    while (attempts < maxAttempts) {
      // Vérifier si l'un des providers est connecté
      if (authProvider.isLogged || smsAuthProvider.isLogged) {
        print('✅ Provider initialisé après ${attempts * delayMs}ms');
        break;
      }

      await Future.delayed(const Duration(milliseconds: delayMs));
      attempts++;
    }

    if (attempts >= maxAttempts) {
      print(
          '⚠️ Timeout initialisation providers après ${maxAttempts * delayMs}ms');
    }
  }

  Future<Map<String, dynamic>> _attemptAutoReconnect(
      AuthProvider authProvider, String storedPhone) async {
    try {
      print('🔄 Tentative de reconnexion automatique pour: $storedPhone');

      // Vérifier d'abord si on a une session mobile valide localement
      final hasValidSession = await authProvider.hasMobileSession();

      if (!hasValidSession) {
        print('❌ Pas de session mobile valide localement');
        return {
          'success': false,
          'requiresSmsVerification': true,
          'reason': 'Session mobile expirée'
        };
      }

      print('✅ Session mobile valide détectée - Tentative de connexion...');

      // Tenter la connexion avec session mobile
      final response = await authProvider.signinWithMobileSession(storedPhone);

      if (response['success'] == true) {
        print('✅ Connexion avec session mobile réussie');

        // Synchroniser les providers si nécessaire
        final smsAuthProvider =
            Provider.of<SMSAuthProvider>(context, listen: false);
        if (!smsAuthProvider.isLogged && authProvider.isLogged) {
          print('🔄 Synchronisation SMSAuthProvider...');
          await smsAuthProvider.syncWithAuthProvider();
        }

        // Mettre à jour UserProvider
        try {
          final userProvider =
              Provider.of<UserProvider>(context, listen: false);
          await userProvider.fetchCurrentUser();
          print('✅ UserProvider mis à jour');
        } catch (e) {
          print('⚠️ Erreur UserProvider (non bloquante): $e');
        }

        return {'success': true};
      }

      print('❌ Échec connexion: ${response['message']}');
      return response;
    } catch (e) {
      print('❌ Erreur reconnexion automatique: $e');
      return {
        'success': false,
        'error': e.toString(),
        'requiresSmsVerification': true
      };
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

                // Info version et sécurité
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
                            Icons.shield_outlined,
                            color: ColorManager.white.withOpacity(0.7),
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Authentification SMS Obligatoire",
                            style: getRegularStyle(
                              color: ColorManager.white.withOpacity(0.7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            color: ColorManager.white.withOpacity(0.7),
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Session 10 jours",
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
