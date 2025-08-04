import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:io_reabo/models/user_model.dart';
import 'package:io_reabo/providers/auth_provider.dart';
import 'package:io_reabo/providers/sms_auth_provider.dart';

class UserProvider with ChangeNotifier {
  //final String hostName = '10.0.2.2:8080';
  final String hostName = '79.137.36.125:8089';
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  User? _currentUser;
  AuthProvider? _authProvider;
  SMSAuthProvider? _smsAuthProvider;
  bool _isLoading = false;

  // Getters
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;

  // Vérifier si l'utilisateur est authentifié (par l'une ou l'autre méthode)
  bool get isAuthenticated {
    return (_authProvider?.isLogged ?? false) ||
        (_smsAuthProvider?.isLogged ?? false);
  }

  // Obtenir le provider actif
  dynamic get activeProvider {
    if (_authProvider?.isLogged ?? false) {
      return _authProvider;
    } else if (_smsAuthProvider?.isLogged ?? false) {
      return _smsAuthProvider;
    }
    return null;
  }

  // Méthode pour mettre à jour la référence à AuthProvider
  void updateAuthProvider(AuthProvider authProvider) {
    _authProvider = authProvider;
    print('✅ UserProvider: AuthProvider mis à jour');

    // Si AuthProvider est connecté, charger les données utilisateur
    if (_authProvider?.isLogged ?? false) {
      _loadUserData();
    }
  }

  // Méthode pour mettre à jour la référence à SMSAuthProvider
  void updateSMSAuthProvider(SMSAuthProvider smsAuthProvider) {
    _smsAuthProvider = smsAuthProvider;
    print('✅ UserProvider: SMSAuthProvider mis à jour');

    // Si SMSAuthProvider est connecté, charger les données utilisateur
    if (_smsAuthProvider?.isLogged ?? false) {
      _loadUserData();
    }
  }

  // Méthode update pour compatibilité avec le code existant
  void update(dynamic authProvider) {
    if (authProvider is AuthProvider) {
      updateAuthProvider(authProvider);
    } else if (authProvider is SMSAuthProvider) {
      updateSMSAuthProvider(authProvider);
    }
  }

  // Charger les données utilisateur depuis le storage ou l'API
  Future<void> _loadUserData() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Essayer d'abord de charger depuis le storage
      final userData = await _loadUserFromStorage();

      if (userData != null) {
        _currentUser = userData;
        notifyListeners();

        // Ensuite, essayer de rafraîchir depuis l'API
        await fetchCurrentUser();
      } else {
        // Si pas de données en cache, charger depuis l'API
        await fetchCurrentUser();
      }
    } catch (e) {
      print('❌ Erreur chargement données utilisateur: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Charger les données utilisateur depuis le storage
  Future<User?> _loadUserFromStorage() async {
    try {
      final userId = await storage.read(key: 'idUser');
      final firstName = await storage.read(key: 'firstName');
      final lastName = await storage.read(key: 'lastName');
      final phone = await storage.read(key: 'phone');

      if (userId != null) {
        return User(
          id: int.tryParse(userId) ?? 0,
          firstName: firstName,
          lastName: lastName,
          phone: phone,
          email: await storage.read(key: 'email'),
        );
      }
      return null;
    } catch (e) {
      print('❌ Erreur lecture storage: $e');
      return null;
    }
  }

  // Récupérer l'utilisateur courant depuis l'API
  Future<void> fetchCurrentUser() async {
    try {
      // Déterminer quel provider utiliser
      dynamic provider = activeProvider;

      if (provider == null) {
        print('❌ Aucun provider actif pour récupérer l\'utilisateur');
        return;
      }

      // Construire la requête selon le type de provider
      http.Response response;

      if (provider is AuthProvider) {
        response = await provider.makeAuthenticatedRequest((token) {
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final uri = Uri.http(hostName, '/auth/getCurrentUser', {
            'cache_bust': timestamp.toString(),
          });

          return http.get(uri, headers: {
            'authorization': 'Bearer $token',
            'Cache-Control': 'no-cache, no-store, must-revalidate',
            'Pragma': 'no-cache',
            'Expires': '0',
          });
        });
      } else if (provider is SMSAuthProvider) {
        // Pour SMSAuthProvider, utiliser directement le token
        final token = provider.token;
        if (token.isEmpty) {
          print('❌ Token vide dans SMSAuthProvider');
          return;
        }

        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final uri = Uri.http(hostName, '/auth/getCurrentUser', {
          'cache_bust': timestamp.toString(),
        });

        response = await http.get(uri, headers: {
          'authorization': 'Bearer $token',
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
          'Expires': '0',
        });
      } else {
        print('❌ Type de provider non reconnu');
        return;
      }

      // Traiter la réponse
      if (response.statusCode == 200) {
        final Map<String, dynamic> body = json.decode(response.body);
        final User user = User.fromJson(body['data']['user']);

        // Sauvegarder en cache
        await _saveUserToStorage(user);

        // Mettre à jour l'utilisateur courant
        updateUser(user);

        print('✅ Utilisateur récupéré: ${user.firstName} ${user.lastName}');
      } else {
        throw Exception('Failed to fetch user: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching current user: $e');
      // En cas d'erreur, garder les données en cache si disponibles
    }
  }

  // Sauvegarder les données utilisateur dans le storage
  Future<void> _saveUserToStorage(User user) async {
    try {
      await storage.write(key: 'idUser', value: user.id.toString());
      if (user.firstName != null) {
        await storage.write(key: 'firstName', value: user.firstName!);
      }
      if (user.lastName != null) {
        await storage.write(key: 'lastName', value: user.lastName!);
      }
      if (user.phone != null) {
        await storage.write(key: 'phone', value: user.phone!);
      }
      if (user.email != null) {
        await storage.write(key: 'email', value: user.email!);
      }
    } catch (e) {
      print('❌ Erreur sauvegarde utilisateur: $e');
    }
  }

  // Mettre à jour l'utilisateur
  void updateUser(User updatedUser) {
    _currentUser = updatedUser;
    notifyListeners();
  }

  // Effacer les données utilisateur
  void clearUser() {
    _currentUser = null;
    notifyListeners();
  }

  // Méthode pour rafraîchir les données utilisateur
  Future<void> refreshUser() async {
    await fetchCurrentUser();
  }

  // Obtenir l'ID de l'utilisateur courant
  int? get currentUserId => _currentUser?.id;

  // Obtenir le nom complet de l'utilisateur
  String get fullName {
    if (_currentUser == null) return '';
    return '${_currentUser!.firstName ?? ''} ${_currentUser!.lastName ?? ''}'
        .trim();
  }

  // Vérifier si les données utilisateur sont disponibles
  bool get hasUserData => _currentUser != null;

  @override
  void dispose() {
    super.dispose();
  }
}
