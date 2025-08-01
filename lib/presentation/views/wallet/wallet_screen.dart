// Sample Screens for new tabs (you can replace these with your actual screens)
import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightGrey,
      appBar: AppBar(
        backgroundColor: ColorManager.primary,
        elevation: 0,
        title: Text(
          'Wallet',
          style: TextStyle(
            color: ColorManager.white,
            fontSize: FontSize.s20,
            fontWeight: FontWeightManager.bold,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false, // Remove back button
      ),
      body: const Center(
        child: Text(
          '💳 Wallet Screen',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
