import 'package:flutter/material.dart';

/// DTU Bazaar design tokens (Material 3 Light).
abstract final class AppColors {
  static const Color deepEmerald = Color(0xFF064E3B);
  static const Color emerald = Color(0xFF047857);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color emeraldGlow = Color(0x2E047857);

  /// Signature lime accent used for primary actions and highlights.
  static const Color primary = Color(0xFFC6FF3D);
  static const Color primaryEdge = Color(0xFF9CD122);

  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color transparent = Color(0x00000000);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderRaised = Color(0xFFCBD5E1);
  static const Color iconTintNeutral = Color(0xFFF1F5F9);

  static const Color shadowSoft = Color(0x140F172A);
  static const Color shadowStrong = Color(0x0D0F172A);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);

  static const Color error = Color(0xFFB91C1C);
  static const Color errorSoft = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);

  /// Full-screen brand gradient for splash, welcome, and quick-details header.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      deepEmerald,
      emerald,
      primary,
      background,
    ],
    stops: [0.0, 0.50, 0.78, 1.0],
  );
}
