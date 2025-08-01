import 'package:flutter/material.dart';
import 'package:io_reabo/service/loginPreferenceService.dart';

class LoginMethodSettingsWidget extends StatefulWidget {
  @override
  _LoginMethodSettingsWidgetState createState() =>
      _LoginMethodSettingsWidgetState();
}

class _LoginMethodSettingsWidgetState extends State<LoginMethodSettingsWidget> {
  bool _prefersSMS = false;

  @override
  void initState() {
    super.initState();
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    final prefers = await LoginPreferenceService.getPrefersSMS();
    setState(() {
      _prefersSMS = prefers;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Méthode de connexion préférée',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Connexion sécurisée SMS'),
              subtitle: const Text('Plus sûre avec vérification par SMS'),
              value: _prefersSMS,
              onChanged: (value) async {
                await LoginPreferenceService.setPrefersSMS(value);
                setState(() {
                  _prefersSMS = value;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(value
                        ? 'Connexion SMS activée par défaut'
                        : 'Connexion classique activée par défaut'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
