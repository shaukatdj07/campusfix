import 'package:flutter/material.dart';

/// 60/30/10 color system.
/// 60%: background and dominant surfaces.
/// 30%: secondary surfaces, borders, supporting text.
/// 10%: accent for primary actions and highlights.
abstract final class AppColors {
  // 60%
  static const Color background = Color(0xFFF1EFEA);
  static const Color surface = Color(0xFFF7F6F2);

  // 30%
  static const Color secondary = Color(0xFFDAD6CB);
  static const Color border = Color(0xFFC4BFB2);
  static const Color textPrimary = Color(0xFF1E2A2F);
  static const Color textSecondary = Color(0xFF55636A);

  // 10%
  static const Color accent = Color(0xFF17675F);
  static const Color onAccent = Color(0xFFF7F6F2);

  static const Color error = Color(0xFFA63A2B);
}
