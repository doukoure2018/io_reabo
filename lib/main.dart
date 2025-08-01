import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:io_reabo/presentation/resources/strings_manager.dart';
import 'package:io_reabo/presentation/resources/theme_manager.dart';
import 'package:io_reabo/presentation/views/firstScreen/first_screen.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/presentation/views/loginpage/widget/ssm_signin_view.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:io_reabo/presentation/views/notFound/not_found_view.dart';
import 'package:io_reabo/presentation/views/splash/splash_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';
import 'package:io_reabo/providers/user_provider.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    FutureBuilder(
      future: _initializeApp(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return const MyAuth();
        }
        return const MaterialApp(
          home: Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          ),
        );
      },
    ),
  );
}

// ✅ SOLUTION 1 : Initialisation correcte des locales
Future<void> _initializeApp() async {
  try {
    print('🌍 Initialisation des locales...');
    // ✅ Correction : Utiliser la bonne méthode d'initialisation
    await initializeDateFormatting('fr_FR', null);
    print('✅ Locales françaises initialisées');
  } catch (e) {
    print('⚠️ Erreur initialisation locales: $e');
    print('ℹ️ L\'application continuera sans les locales françaises');
    // Ne pas bloquer l'application si les locales échouent
  }
}

class MyAuth extends StatefulWidget {
  const MyAuth({super.key});

  @override
  State<MyAuth> createState() => _MyAuthState();
}

class _MyAuthState extends State<MyAuth> {
  // ✅ SOLUTION : Créer les providers une seule fois et les garder stables
  late final AuthProvider authProvider;
  late final SMSAuthProvider smsAuthProvider;
  late final UserProvider userProvider;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();

    // ✅ Créer les instances UNE SEULE FOIS
    authProvider = AuthProvider();
    smsAuthProvider = SMSAuthProvider();
    userProvider = UserProvider();

    // ✅ Configurer les références AVANT l'initialisation
    _setupProviderReferences();

    // ✅ Initialiser de façon asynchrone
    _initializeProviders();
  }

  void _setupProviderReferences() {
    // Injecter AuthProvider dans SMSAuthProvider
    smsAuthProvider.setAuthProvider(authProvider);

    // Configurer UserProvider avec les deux providers
    userProvider.updateAuthProvider(authProvider);
    userProvider.updateSMSAuthProvider(smsAuthProvider);

    print('🔗 Références entre providers configurées');
  }

  Future<void> _initializeProviders() async {
    try {
      print('🚀 === DÉBUT INITIALISATION PROVIDERS ===');

      // 1. Initialiser AuthProvider
      print('🔍 Initialisation AuthProvider...');
      await authProvider.initAuth();
      print('✅ AuthProvider - isLogged: ${authProvider.isLogged}');

      // 2. Initialiser SMSAuthProvider
      print('🔍 Initialisation SMSAuthProvider...');
      await smsAuthProvider.initAuth();
      print('✅ SMSAuthProvider - isLogged: ${smsAuthProvider.isLogged}');

      // 3. Synchroniser si nécessaire
      if (smsAuthProvider.isLogged && !authProvider.isLogged) {
        print('🔄 Synchronisation SMSAuthProvider -> AuthProvider');
        await smsAuthProvider.syncWithAuthProvider();
      }

      // 4. Marquer comme initialisé
      setState(() {
        _isInitialized = true;
      });

      print('✅ === INITIALISATION TERMINÉE ===');
      print('📊 État final:');
      print('   - AuthProvider.isLogged: ${authProvider.isLogged}');
      print('   - SMSAuthProvider.isLogged: ${smsAuthProvider.isLogged}');
      print(
          '   - UserProvider.isAuthenticated: ${userProvider.isAuthenticated}');
    } catch (e, stackTrace) {
      print('❌ Erreur initialisation: $e');
      print('📍 Stack trace: $stackTrace');

      // Marquer comme initialisé même en cas d'erreur pour éviter le blocage
      setState(() {
        _isInitialized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Afficher un loader tant que l'initialisation n'est pas terminée
    if (!_isInitialized) {
      return MaterialApp(
        theme: getApplicationTheme(),
        debugShowCheckedModeBanner: false,
        home: const Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text('Initialisation des services...'),
              ],
            ),
          ),
        ),
      );
    }

    // ✅ SOLUTION : Utiliser ChangeNotifierProvider.value pour éviter les reconstructions
    return MultiProvider(
      providers: [
        // ✅ Provider stable avec .value
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
        ),

        // ✅ Provider stable avec .value
        ChangeNotifierProvider<SMSAuthProvider>.value(
          value: smsAuthProvider,
        ),

        // ✅ Provider stable avec .value
        ChangeNotifierProvider<UserProvider>.value(
          value: userProvider,
        ),
      ],
      child: MaterialApp(
        theme: getApplicationTheme(),
        debugShowCheckedModeBanner: false,
        title: AppStrings.auth,
        // ✅ Ajouter le support des locales si nécessaire
        locale: const Locale('fr', 'FR'),
        home: const SplashView(),
        onGenerateRoute: (settings) {
          if (settings.name == FirstScreenView.routeName) {
            return MaterialPageRoute(builder: (_) => const FirstScreenView());
          } else if (settings.name == HomeView.routeName) {
            return MaterialPageRoute(builder: (_) => const HomeView());
          } else if (settings.name == SigninView.routeName) {
            return MaterialPageRoute(builder: (_) => const SigninView());
          } else if (settings.name == SMSSigninView.routeName) {
            return MaterialPageRoute(builder: (_) => const SMSSigninView());
          } else {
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
    print('🗑️ Disposal des providers...');
    // Disposer les providers dans l'ordre inverse
    userProvider.dispose();
    smsAuthProvider.dispose();
    authProvider.dispose();
    super.dispose();
  }
}
