import 'package:flutter/material.dart';

/// Palette del sito Quali.t, con varianti scurite per il contrasto WCAG AA (RNF7).
class C {
  static const green = Color(0xFF7FA572);
  static const greenDark = Color(0xFF39522F);
  static const header = Color(0xFF4F7345); // bianco su header: 5.4:1
  static const greenPale = Color(0xFFE8F0E5);
  static const greenSoft = Color(0xFFCFDFC9);
  static const cream = Color(0xFFF1EDE3);
  static const creamLight = Color(0xFFFCFAF7);
  static const terra = Color(0xFFB5532C); // bianco su terracotta: 4.9:1
  static const terraText = Color(0xFFA34A26);
  static const terraPale = Color(0xFFF6E2D9);
  static const text = Color(0xFF2C3A27);
  static const muted = Color(0xFF5B6656);
  static const border = Color(0xFFDDD6C6);
  static const yellow = Color(0xFFFBEFC6);
  static const danger = Color(0xFFA32F1D);
  static const dangerPale = Color(0xFFF8DCD7);
  static const star = Color(0xFFC98A1A);
  static const openGreen = Color(0xFF2F6B2A);
  static const tints = [
    Color(0xFFE7EFE2),
    Color(0xFFF6E6DC),
    Color(0xFFFBF0CD),
    Color(0xFFE5ECF3)
  ];
}

const kFontBody = 'Inter';
const kFontDisplay = 'Fraunces';

TextStyle display(double size,
        {Color color = C.greenDark, FontWeight weight = FontWeight.w700}) =>
    TextStyle(
        fontFamily: kFontDisplay,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.15);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.header,
    brightness: Brightness.light,
  ).copyWith(
    primary: C.header,
    onPrimary: Colors.white,
    secondary: C.terra,
    onSecondary: Colors.white,
    error: C.danger,
    surface: C.cream,
    onSurface: C.text,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kFontBody,
    scaffoldBackgroundColor: C.cream,
    canvasColor: C.cream,
    dividerColor: C.border,
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.greenDark,
      contentTextStyle: TextStyle(
          fontFamily: kFontBody,
          color: Colors.white,
          fontWeight: FontWeight.w600),
    ),
  );
}
