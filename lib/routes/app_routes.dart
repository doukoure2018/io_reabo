import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/views/homepages/home_view.dart';
import 'package:io_reabo/presentation/views/profilpage/profil_view.dart';
import 'package:io_reabo/presentation/views/profilpage/widgets/decodeur_input_view.dart';
import 'package:io_reabo/presentation/views/profilpage/widgets/subscription_selection_view.dart';

class AppRoutes {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case HomeView.routeName:
        return MaterialPageRoute(builder: (_) => const ProfilView());

      // ✅ Nouvelle route pour la saisie du décodeur
      case DecoderInputView.routeName:
        return MaterialPageRoute(builder: (_) => const DecoderInputView());

      // ✅ Route mise à jour pour SubscriptionSelectionView avec paramètre
      case SubscriptionSelectionView.routeName:
        final args = settings.arguments as Map<String, dynamic>?;
        final decoderNumber = args?['decoderNumber'] as String? ?? '';

        // Vérification que le paramètre est fourni
        if (decoderNumber.isEmpty) {
          return MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('Erreur')),
              body: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error, size: 64, color: Colors.red),
                    SizedBox(height: 16),
                    Text(
                      'Numéro de décodeur requis',
                      style: TextStyle(fontSize: 18),
                    ),
                    Text(
                      'Veuillez d\'abord saisir votre numéro de décodeur',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return MaterialPageRoute(
          builder: (_) =>
              SubscriptionSelectionView(decoderNumber: decoderNumber),
        );

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(
              title: const Text('Page non trouvée'),
              backgroundColor: Colors.red,
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Route "${settings.name}" introuvable',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pushReplacementNamed(
                      _,
                      HomeView.routeName,
                    ),
                    child: const Text('Retour à l\'accueil'),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}

// ✅ Méthodes utilitaires pour la navigation
class NavigationHelper {
  // Navigation vers la sélection d'abonnement avec décodeur
  static void navigateToSubscriptionSelection(
    BuildContext context,
    String decoderNumber,
  ) {
    Navigator.pushNamed(
      context,
      SubscriptionSelectionView.routeName,
      arguments: {'decoderNumber': decoderNumber},
    );
  }

  // Navigation directe (sans passer par les routes nommées)
  static void navigateToSubscriptionSelectionDirect(
    BuildContext context,
    String decoderNumber,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubscriptionSelectionView(
          decoderNumber: decoderNumber,
        ),
      ),
    );
  }

  // Navigation vers la saisie du décodeur
  static void navigateToDecoderInput(BuildContext context) {
    Navigator.pushNamed(context, DecoderInputView.routeName);
  }

  // Navigation directe vers la saisie du décodeur
  static void navigateToDecoderInputDirect(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DecoderInputView(),
      ),
    );
  }
}
