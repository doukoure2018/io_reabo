import 'package:flutter/material.dart';
import 'package:io_reabo/presentation/resources/color_manager.dart';
import 'package:io_reabo/presentation/resources/font_manager.dart';
import 'package:io_reabo/presentation/resources/styles_manager.dart';
import 'package:io_reabo/presentation/resources/values_manager.dart';

ThemeData getApplicationTheme() {
  return ThemeData(
    // main colors of the app
    primaryColor: ColorManager.white,
    primaryColorLight: ColorManager.white,
    primaryColorDark: ColorManager.grey1,
    disabledColor: ColorManager.grey1,
    scaffoldBackgroundColor: ColorManager.white,

    // accent and brand colors
    colorScheme: ColorScheme.light(
      primary: ColorManager.primary, // Navy blue for brand identity
      secondary: ColorManager.secondary, // Turquoise as accent
      surface: ColorManager.white,
      onPrimary: ColorManager.white,
      onSecondary: ColorManager.white,
      onSurface: ColorManager.darkGrey,
    ),

    // ripple color
    splashColor: ColorManager.secondary.withValues(alpha: 0.3),
    hintColor: ColorManager.grey,

    // card view theme
    cardTheme: CardThemeData(
      color: ColorManager.white,
      shadowColor: ColorManager.grey.withValues(alpha: 0.3),
      elevation: AppSize.s2,
    ),

    // App bar theme
    appBarTheme: AppBarTheme(
      centerTitle: true,
      color: ColorManager.white,
      elevation: AppSize.s1,
      shadowColor: ColorManager.grey.withValues(alpha: 0.3),
      titleTextStyle: getSemiBoldStyle(
        color: ColorManager.primary, // Navy text on white background
        fontSize: FontSize.s16,
      ),
      iconTheme: IconThemeData(
        color: ColorManager.primary,
      ),
    ),

    // Button theme
    buttonTheme: ButtonThemeData(
      shape: const StadiumBorder(),
      disabledColor: ColorManager.grey1,
      buttonColor: ColorManager.primary,
      splashColor: ColorManager.primaryOpacity70,
    ),

    // Elevated Button
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        textStyle: getRegularStyle(color: ColorManager.white),
        backgroundColor: ColorManager.primary,
        foregroundColor: ColorManager.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSize.s12),
        ),
      ),
    ),

    // Text Button
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ColorManager.primary, // Navy for text buttons
        textStyle: getMediumStyle(color: ColorManager.primary),
      ),
    ),

    // Text theme
    textTheme: TextTheme(
      displayMedium:
          getSemiBoldStyle(color: ColorManager.primary, fontSize: FontSize.s16),
      displaySmall:
          getRegularStyle(color: ColorManager.darkGrey, fontSize: FontSize.s16),
      titleSmall:
          getMediumStyle(color: ColorManager.darkGrey, fontSize: FontSize.s14),
      bodyLarge:
          getMediumStyle(color: ColorManager.darkGrey, fontSize: FontSize.s14),
      labelLarge: getRegularStyle(color: ColorManager.grey1),
      bodyMedium: getRegularStyle(
        color: ColorManager.grey,
      ),
    ),

    // form field theme
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ColorManager.white,
      contentPadding: const EdgeInsets.all(AppPadding.p8),
      // hint style
      hintStyle: getRegularStyle(color: ColorManager.grey1),
      // label style
      labelStyle: getMediumStyle(color: ColorManager.darkGrey),
      // error style
      errorStyle: getRegularStyle(color: ColorManager.error),
      // enabled border
      enabledBorder: OutlineInputBorder(
          borderSide:
              BorderSide(color: ColorManager.lightGrey, width: AppSize.s1),
          borderRadius: const BorderRadius.all(Radius.circular(AppSize.s8))),
      // focused border
      focusedBorder: OutlineInputBorder(
          borderSide:
              BorderSide(color: ColorManager.primary, width: AppSize.s1_5),
          borderRadius: const BorderRadius.all(Radius.circular(AppSize.s8))),
      // error border
      errorBorder: OutlineInputBorder(
          borderSide:
              BorderSide(color: ColorManager.error, width: AppSize.s1_5),
          borderRadius: const BorderRadius.all(Radius.circular(AppSize.s8))),
      // focused error border
      focusedErrorBorder: OutlineInputBorder(
          borderSide:
              BorderSide(color: ColorManager.primary, width: AppSize.s1_5),
          borderRadius: const BorderRadius.all(Radius.circular(AppSize.s8))),
    ),

    // Divider theme
    dividerTheme: DividerThemeData(
      color: ColorManager.lightGrey.withValues(alpha: 0.5),
      thickness: AppSize.s0_5,
    ),

    // Progress indicator theme
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: ColorManager.secondary,
    ),

    // BottomNavigationBar theme
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: ColorManager.white,
      selectedItemColor: ColorManager.primary,
      unselectedItemColor: ColorManager.grey,
      elevation: AppSize.s8,
      type: BottomNavigationBarType.fixed,
    ),
  );
}
