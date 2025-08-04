import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:io_reabo/presentation/resources/strings_manager.dart';
import 'package:io_reabo/presentation/resources/theme_manager.dart';
import 'package:io_reabo/presentation/views/creditpages/credit_histo_view.dart';
import 'package:io_reabo/presentation/views/firstScreen/first_screen.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:io_reabo/presentation/views/loginpage/widget/ssm_signin_view.dart';
import 'package:io_reabo/presentation/views/notFound/not_found_view.dart';
import 'package:io_reabo/presentation/views/splash/splash_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';
import 'package:io_reabo/providers/user_provider.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyAuth());
}

class MyAuth extends StatefulWidget {
  const MyAuth({super.key});

  @override
  State<MyAuth> createState() => _MyAuthState();
}

class _MyAuthState extends State<MyAuth> {
  late final AuthProvider authProvider;
  late final SMSAuthProvider smsAuthProvider;
  late final UserProvider userProvider;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeProviders();
  }

  Future<void> _initializeProviders() async {
    try {
      print('🚀 === DÉBUT INITIALISATION PROVIDERS ===');

      // Initialiser les locales
      await initializeDateFormatting('fr_FR', null);

      // Créer les providers
      authProvider = AuthProvider();
      smsAuthProvider = SMSAuthProvider();
      userProvider = UserProvider();

      // Configurer les références AVANT l'initialisation
      smsAuthProvider.setAuthProvider(authProvider);
      userProvider.updateAuthProvider(authProvider);
      userProvider.updateSMSAuthProvider(smsAuthProvider);

      // Initialiser AuthProvider en premier
      await authProvider.initAuth();

      // Puis SMSAuthProvider
      await smsAuthProvider.initAuth();

      // Synchroniser si nécessaire (une seule fois)
      if (smsAuthProvider.isLogged && !authProvider.isLogged) {
        print('🔄 Synchronisation nécessaire');
        await smsAuthProvider.syncWithAuthProvider();
      } else if (authProvider.isLogged && !smsAuthProvider.isLogged) {
        // Synchroniser dans l'autre sens si nécessaire
        smsAuthProvider.token = authProvider.token;
        smsAuthProvider.refreshToken = authProvider.refreshToken;
        smsAuthProvider.isLogged = authProvider.isLogged;
      }

      print('✅ === INITIALISATION TERMINÉE ===');
      print('📊 État final:');
      print('   - AuthProvider.isLogged: ${authProvider.isLogged}');
      print('   - SMSAuthProvider.isLogged: ${smsAuthProvider.isLogged}');

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e, stackTrace) {
      print('❌ Erreur initialisation: $e');
      print('📍 Stack trace: $stackTrace');

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        theme: getApplicationTheme(),
        debugShowCheckedModeBanner: false,
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<SMSAuthProvider>.value(value: smsAuthProvider),
        ChangeNotifierProvider<UserProvider>.value(value: userProvider),
      ],
      child: MaterialApp(
        theme: getApplicationTheme(),
        debugShowCheckedModeBanner: false,
        title: AppStrings.auth,
        locale: const Locale('fr', 'FR'),
        home: const SplashView(),
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case FirstScreenView.routeName:
              return MaterialPageRoute(builder: (_) => const FirstScreenView());
            case HomeView.routeName:
              return MaterialPageRoute(builder: (_) => const HomeView());
            case SigninView.routeName:
              return MaterialPageRoute(builder: (_) => const SigninView());
            case SMSSigninView.routeName:
              return MaterialPageRoute(builder: (_) => const SMSSigninView());
            case CreditHistoryView.routeName:
              return MaterialPageRoute(
                  builder: (_) => const CreditHistoryView());
            default:
              return null;
          }
        },
        onUnknownRoute: (settings) => MaterialPageRoute(
          builder: (_) => const NotFoundView(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    userProvider.dispose();
    smsAuthProvider.dispose();
    authProvider.dispose();
    super.dispose();
  }
}
