// ignore_for_file: solvro_config/avoid_hardcoded_color

import "package:flutter/material.dart";

abstract final class AppColors {
  static const background = Color(0xFFFFFFFF);
  static const foreground = Color(0xFF121721);
  static const card = Color(0xFFFCFCFC);
  static const cardForeground = Color(0xFF1B2232);
  static const popover = Color(0xFFFFFFFF);
  static const popoverForeground = Color(0xFF242E42);
  static const primary = Color(0xFF3B7FE7);
  static const primaryForeground = Color(0xFFF3F5F8);
  static const secondary = Color(0xFFE6EBEF);
  static const secondaryForeground = Color(0xFF242D42);
  static const muted = Color(0xFFD9E5F2);
  static const mutedForeground = Color(0xFF3D5275);
  static const accent = Color(0xFFE7EFF7);
  static const accentForeground = Color(0xFF354664);
  static const destructive = Color(0xFFE7000B);
  static const border = Color(0xFFC6D5EC);
  static const input = Color(0xFFEFF2F5);
  static const ring = Color(0xFF799DD2);

  static const cardGradientFrom = Color(0xFFFFFFFF);
  static const cardGradientTo = Color(0xFFE5F0FF);
  static const ctaGradientFrom = Color(0xFF408CFF);
  static const ctaGradientTo = Color(0xFF1D5BB9);
  static const backgroundGradientFrom = Color(0xFFA9C4EB);
  static const backgroundGradientTo = Color(0xFFD2DAE5);

  static const green500 = Color(0xFF00C950);
  static const green600 = Color(0xFF00A63E);
  static const greenText = Color(0xFF00682A);

  static const yellow500 = Color(0xFFF0B100);
  static const yellow600 = Color(0xFFD08700);
  static const yellowText = Color(0xFF8A5700);

  static const red500 = Color(0xFFFB2C36);
  static const red600 = Color(0xFFE7000B);
  static const redText = Color(0xFFC10007);

  static const emerald500 = Color(0xFF00BC7D);
  static const emerald600 = Color(0xFF009966);
  static const emeraldText = Color(0xFF006743);

  static const blue500 = Color(0xFF2B7FFF);
  static const blue600 = Color(0xFF155DFC);

  static const fuchsia500 = Color(0xFFE12AFB);
  static const fuchsia600 = Color(0xFFC800DE);

  static const gray500 = Color(0xFF6A7282);
  static const gray600 = Color(0xFF4A5565);

  static const navActiveIcon = Color(0xFF1A5EC2);
  static const flashcardBackTagText = Color(0xFF1851A6);

  static Color get cardRing => foreground.withValues(alpha: 0.1);
  static Color get subtleRing => foreground.withValues(alpha: 0.08);
  static Color get divider => border.withValues(alpha: 0.6);
  static Color get navBorder => border.withValues(alpha: 0.7);
}
