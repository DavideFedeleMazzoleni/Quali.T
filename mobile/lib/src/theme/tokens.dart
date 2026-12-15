// US-02 / T-16: design token dalla palette del prototipo Vue
// (origin/frontend:src/assets/base.css). Solo costanti, nessuna logica.
import 'package:flutter/material.dart';

abstract final class DesignToken {
  static const Color verdeScuro = Color(0xFF41513B);
  static const Color verde = Color(0xFF61734F);
  static const Color verdeChiaro = Color(0xFF7D8F5F);
  static const Color crema = Color(0xFFF4EDE7);
  static const Color arancio = Color(0xFFD57853);

  // Testo di errore: derivato scuro dell'arancio, contrasto >= 4.5:1 su bianco
  // e crema (l'arancio puro e' 3.16:1 su bianco, sotto la soglia AA).
  static const Color erroreTesto = Color(0xFF9C3D1E);
  static const Color testoSecondario = Color(0xFF5A5A52);

  static const double spazioXs = 4;
  static const double spazioS = 8;
  static const double spazioM = 16;
  static const double spazioL = 24;
  static const double spazioXl = 32;

  static const double raggioS = 8;
  static const double raggioM = 16;
  static const double raggioL = 24;
}
