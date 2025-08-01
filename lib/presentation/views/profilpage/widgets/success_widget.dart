import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';

class SuccessWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onContinue;

  const SuccessWidget({
    super.key,
    required this.message,
    this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: ColorManager.white,
              fontSize: FontSize.s18,
              fontWeight: FontWeightManager.medium,
              fontFamily: FontConstants.fontFamily,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          if (onContinue != null)
            ElevatedButton(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Continuer',
                style: TextStyle(
                  color: ColorManager.white,
                  fontSize: FontSize.s16,
                  fontWeight: FontWeightManager.medium,
                  fontFamily: FontConstants.fontFamily,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
