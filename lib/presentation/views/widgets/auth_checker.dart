// AuthChecker Widget - Use this to decide when to show MainAppScreen
import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:io_reabo/presentation/views/splash/splash_view.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class AuthChecker extends StatelessWidget {
  const AuthChecker({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        // Check authentication status
        if (authProvider.isLoading) {
          return const SplashView();
        } else if (authProvider.isLogged) {
          return const HomeView();
        } else {
          return const SigninView();
        }
      },
    );
  }
}
