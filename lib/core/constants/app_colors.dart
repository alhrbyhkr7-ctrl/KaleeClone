import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand & Macro Tokens (extracted from Kalee palette)
  static const Color primary = Color(0xFF16A34A);
  static const Color primaryDark = Color(0xFF22C55E);
  static const Color calories = Color(0xFFF97316);
  static const Color protein = Color(0xFFDC2626);
  static const Color carbs = Color(0xFF3B82F6);
  static const Color fat = Color(0xFF059669);
  static const Color water = Color(0xFF0EA5E9);

  // Light Surface & Text
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF1A1A1A);
  static const Color lightTextSecondary = Color(0xFF4F4F4F);
  static const Color lightBorder = Color(0xFFE5E7EB);
  static const Color lightTrack = Color(0xFFE5E7EB);

  // Dark Surface & Text
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkTrack = Color(0xFF334155);

  // Tints
  static const Color cameraBg = Color(0xFFF0FDF4);
  static const Color quickAddBg = Color(0xFFFFF7ED);
  static const Color waterBtnBg = Color(0xFFE0F2FE);
  static const Color waterBtnText = Color(0xFF075985);
}
