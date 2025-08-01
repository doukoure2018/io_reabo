import 'package:flutter/material.dart';

// Gestion des colors de la plateforme
class ColorManager {
  static Color primary =
      HexColor.fromHex("#2E3192"); // Bleu foncé/violet du logo
  static Color secondary =
      HexColor.fromHex("#00B4D8"); // Bleu turquoise du logo
  static Color darkGrey = HexColor.fromHex("#525252");
  static Color grey = HexColor.fromHex("#737477");
  static Color lightGrey = HexColor.fromHex("#9E9E9E");
  static Color white70 = white.withValues(alpha: 0.7);
  static Color primaryOpacity70 =
      HexColor.fromHex("#B32E3192"); // Updated opacity for new primary

  // new colors
  static Color darkPrimary =
      HexColor.fromHex("#1E1F5A"); // Darker shade of logo blue
  static Color grey1 = HexColor.fromHex("#707070");
  static Color grey2 = HexColor.fromHex("#797979");
  static Color white = HexColor.fromHex("#FFFFFF");
  static Color error = HexColor.fromHex("#e61f34"); // red color
  static Color black = HexColor.fromHex("#000000");

  // Additional colors for better theming
  static Color lightBlue = HexColor.fromHex("#E6F7FC"); // Light blue background
  static Color mediumBlue =
      HexColor.fromHex("#7DD3E0"); // Medium blue for accents
  static Color darkBlue = HexColor.fromHex("#1A1B47"); // Very dark blue
}

extension HexColor on Color {
  static Color fromHex(String hexColorString) {
    hexColorString = hexColorString.replaceAll('#', '');
    if (hexColorString.length == 6) {
      hexColorString = "FF$hexColorString"; // 8 char with opacity 100%
    }
    return Color(int.parse(hexColorString, radix: 16));
  }
}
