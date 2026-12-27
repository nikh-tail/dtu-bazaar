import 'package:flutter/material.dart';

/// DTU Bazaar design tokens (Material 3 Light).
abstract final class AppColors {
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);

  /// Signature lime accent used for primary actions and highlights.
  static const Color primary = Color(0xFFC6FF3D);

  /// Emerald accent used for trust badges, secondary highlights, and success.
  static const Color emerald = Color(0xFF047857);
  static const Color emeraldSoft = Color(0xFFECFDF5);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);

  static const Color error = Color(0xFFB91C1C);
  static const Color errorSoft = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);
}
