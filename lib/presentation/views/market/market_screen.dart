import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';

class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightGrey,
      appBar: AppBar(
        backgroundColor: ColorManager.primary,
        elevation: 0,
        title: Text(
          'Market',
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
          '📈 Market Screen',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
