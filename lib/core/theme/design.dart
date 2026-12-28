import 'package:flutter/material.dart';
export 'package:flutter/material.dart';

abstract final class LensColors {
  static const navy = Color(0xff102c59);
  static const blue = Color(0xff2563eb);
  static const lightBlue = Color(0xff8db8ff);
  static const background = Color(0xfff7f8fa);
  static const line = Color(0xffdfe5ee);
  static const muted = Color(0xff52627a);
  static const pale = Color(0xffeaf1ff);
  static const green = Color(0xff247451);
  static const amber = Color(0xff946000);
  static const red = Color(0xffae3943);
}

extension LensLanguage on BuildContext {
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  String l(String en, String ar) => isArabic ? ar : en;
}

ThemeData lensTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: LensColors.blue).copyWith(
    primary: LensColors.blue,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: LensColors.navy,
  ),
  scaffoldBackgroundColor: LensColors.background,
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w800,
      color: LensColors.navy,
      height: 1.15,
      letterSpacing: -1,
    ),
    headlineMedium: TextStyle(
      fontSize: 25,
      fontWeight: FontWeight.w800,
      color: LensColors.navy,
      height: 1.2,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: LensColors.navy,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: LensColors.navy,
    ),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: LensColors.navy),
    bodyMedium: TextStyle(fontSize: 14, height: 1.55, color: LensColors.muted),
    bodySmall: TextStyle(fontSize: 12, height: 1.4, color: LensColors.muted),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: LensColors.line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: LensColors.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: LensColors.blue, width: 1.5),
    ),
  ),
);
