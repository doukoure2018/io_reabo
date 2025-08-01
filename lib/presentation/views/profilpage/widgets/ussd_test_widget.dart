// widgets/ussd_test_widget.dart
import 'package:flutter/material.dart';
import 'package:io_reabo/service/ussd_service.dart';
import 'package:io_reabo/utils/formatter.dart';

class USSDTestWidget extends StatefulWidget {
  const USSDTestWidget({super.key});

  @override
  State<USSDTestWidget> createState() => _USSDTestWidgetState();
}

class _USSDTestWidgetState extends State<USSDTestWidget> {
  final List<double> _testAmounts = [80000, 160000, 220000, 380000];
  bool _canExecuteUSSD = false;

  @override
  void initState() {
    super.initState();
    _checkUSSDSupport();
  }

  Future<void> _checkUSSDSupport() async {
    final canExecute = await USSDService.canExecuteUSSD();
    setState(() {
      _canExecuteUSSD = canExecute;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A174A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A174A),
        title: const Text(
          'Test Code USSD Canal+',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        // ✅ Added SingleChildScrollView
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusCard(),
            const SizedBox(height: 24),
            _buildCodeFormatCard(),
            const SizedBox(height: 24),
            _buildTestAmountsCard(),
            const SizedBox(height: 24),
            _buildInstructionsCard(),
            const SizedBox(height: 24), // ✅ Added bottom spacing
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _canExecuteUSSD
            ? Colors.green.withOpacity(0.1)
            : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _canExecuteUSSD
              ? Colors.green.withOpacity(0.3)
              : Colors.red.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _canExecuteUSSD ? Icons.check_circle : Icons.error,
                color: _canExecuteUSSD ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 8),
              const Text(
                'Support USSD',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _canExecuteUSSD
                ? 'Votre appareil supporte l\'exécution de codes USSD'
                : 'Votre appareil ne supporte pas l\'exécution de codes USSD',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeFormatCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Format du code USSD Canal+',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '*144*6*527783*MONTANT#',
              style: TextStyle(
                color: Colors.orange,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Où MONTANT est le prix de votre abonnement',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestAmountsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tester avec différents montants',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(_testAmounts.length, (index) {
            final amount = _testAmounts[index];
            final ussdCode = USSDService.generateUSSDCode(amount);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          PriceFormatter.formatGNF(amount),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          ussdCode,
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed:
                        _canExecuteUSSD ? () => _testUSSDCode(amount) : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                    child: const Text(
                      'Tester',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInstructionsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info, color: Colors.blue),
              SizedBox(width: 8),
              Text(
                'Instructions',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            '1. Assurez-vous d\'avoir suffisamment de crédit',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          SizedBox(height: 6),
          Text(
            '2. Le code USSD ouvrira votre application téléphone',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          SizedBox(height: 6),
          Text(
            '3. Appuyez sur le bouton d\'appel pour exécuter',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          SizedBox(height: 6),
          Text(
            '4. Suivez les instructions à l\'écran',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Future<void> _testUSSDCode(double amount) async {
    final confirmed = await USSDService.showUSSDConfirmation(context, amount);

    if (confirmed) {
      final success = await USSDService.executePaymentUSSD(amount);

      if (success) {
        USSDService.showUSSDSuccessMessage(context);
      } else {
        USSDService.showUSSDErrorMessage(context);
      }
    }
  }
}
