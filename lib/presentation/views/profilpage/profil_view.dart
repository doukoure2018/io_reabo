import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';

class ProfilView extends StatelessWidget {
  const ProfilView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.lightGrey,
      appBar: AppBar(
        backgroundColor: ColorManager.primary,
        elevation: 0,
        title: Text(
          'Notifications',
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
          'This is profil view Screen',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
