// Créer un nouveau fichier: lib/widgets/session_wrapper.dart

import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/views/loginpage/signin_view.dart';
import 'package:provider/provider.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';
import 'package:io_reabo/exceptions/session_expired_exception.dart';
import 'package:io_reabo/presentation/views/firstScreen/first_screen.dart';

class SessionWrapper extends StatefulWidget {
  final Widget child;
  final Function()? onSessionExpired;

  const SessionWrapper({
    Key? key,
    required this.child,
    this.onSessionExpired,
  }) : super(key: key);

  @override
  State<SessionWrapper> createState() => _SessionWrapperState();
}

class _SessionWrapperState extends State<SessionWrapper> {
  @override
  void initState() {
    super.initState();
    // Écouter les changements d'authentification
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthStatus();
    });
  }

  void _checkAuthStatus() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final smsAuthProvider =
        Provider.of<SMSAuthProvider>(context, listen: false);

    // Si aucun provider n'est connecté, rediriger
    if (!authProvider.isLogged && !smsAuthProvider.isLogged) {
      _handleSessionExpired();
    }
  }

  void _handleSessionExpired() {
    if (widget.onSessionExpired != null) {
      widget.onSessionExpired!();
    } else {
      // Redirection par défaut vers SigninView
      Navigator.of(context).pushNamedAndRemoveUntil(
        SigninView.routeName,
        (route) => false,
      );
    }

    // Afficher un message à l'utilisateur
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Votre session a expiré. Veuillez vous reconnecter.'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Écouter les changements d'état d'authentification
    return Consumer2<AuthProvider, SMSAuthProvider>(
      builder: (context, authProvider, smsAuthProvider, _) {
        // Vérifier si l'utilisateur est toujours connecté
        if (!authProvider.isLogged && !smsAuthProvider.isLogged) {
          // Déclencher la redirection après le build
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _handleSessionExpired();
          });
        }

        return widget.child;
      },
    );
  }
}

// Extension pour faciliter l'utilisation
extension SessionHandling on BuildContext {
  Future<T?> executeWithSessionHandling<T>(
    Future<T> Function() action, {
    Function()? onSessionExpired,
  }) async {
    try {
      return await action();
    } on SessionExpiredException catch (e) {
      print('🔒 Session expirée détectée: ${e.message}');

      // Afficher un message
      ScaffoldMessenger.of(this).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );

      // Exécuter le callback ou rediriger
      if (onSessionExpired != null) {
        onSessionExpired();
      } else {
        Navigator.of(this).pushNamedAndRemoveUntil(
          SigninView.routeName,
          (route) => false,
        );
      }

      return null;
    } catch (e) {
      // Autres erreurs
      rethrow;
    }
  }
}
