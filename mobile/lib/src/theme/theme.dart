// US-02 / T-16: tema Material 3 — sfondo crema, card bianche, Fraunces per i
// titoli e Inter per il testo, pulsante primario verde scuro a pillola.
// Tema chiaro forzato (coerente col prototipo); nessun tema scuro richiesto.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qualit_mobile/src/theme/tokens.dart';

ThemeData creaTema() {
  // Niente GoogleFonts.*TextTheme(): in google_fonts v9 restituiscono il
  // TextTheme di package:material_ui, incompatibile con quello di Flutter.
  final TextTheme base = ThemeData.light(useMaterial3: true).textTheme;
  final TextTheme titoli = base.apply(
    fontFamily: GoogleFonts.inter().fontFamily,
    displayColor: DesignToken.verdeScuro,
    bodyColor: DesignToken.verdeScuro,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: DesignToken.verdeScuro,
      surface: Colors.white,
    ).copyWith(
      primary: DesignToken.verdeScuro,
      onPrimary: Colors.white,
      secondary: DesignToken.verde,
      tertiary: DesignToken.arancio,
    ),
    scaffoldBackgroundColor: DesignToken.crema,
    textTheme: titoli.copyWith(
      titleLarge: GoogleFonts.fraunces(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: DesignToken.verdeScuro,
      ),
      headlineSmall: GoogleFonts.fraunces(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: DesignToken.verdeScuro,
        fontStyle: FontStyle.italic,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 16,
        color: DesignToken.verdeScuro,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: DesignToken.verdeScuro,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DesignToken.raggioL),
        ),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DesignToken.raggioM),
        side: const BorderSide(color: Color(0xFFE3D9CC)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignToken.raggioS),
        borderSide: const BorderSide(color: Color(0xFFCFC4B2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignToken.raggioS),
        borderSide: const BorderSide(color: Color(0xFFCFC4B2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignToken.raggioS),
        borderSide: const BorderSide(color: DesignToken.verde, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignToken.raggioS),
        borderSide: const BorderSide(color: DesignToken.arancio, width: 2),
      ),
    ),
  );
}
