import 'package:flutter/material.dart';

/// Font families bundled in assets/fonts: the same Literata and
/// Source Sans 3 the web self-hosts with @fontsource (SIL OFL 1.1).
abstract final class AppFonts {
  static const serif = 'Literata';
  static const sans = 'SourceSans3';
}

/// BOOKIA color tokens: the leather palette of BookiaWeb (tailwind.config.js),
/// the same one the approved mockups (propuesta_movil) were drawn with.
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF8F4F22);
  static const primaryDark = Color(0xFF6F3C1C);
  static const brown = Color(0xFF4F2B16);
  static const espresso = Color(0xFF331C0F);
  static const gold = Color(0xFFD9A066);

  // Surfaces
  static const background = Color(0xFFFBF7F0);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceTint = Color(0xFFFBF3EA);
  static const sand = Color(0xFFF7E8D7);
  static const kraft = Color(0xFFF4E2CC);
  // Hairline rules of the web's "printed page" look (cards, dividers).
  static const border = Color(0xFFE8D9C4);
  static const rule = border;

  // Gradient of the app icon (logo/bookia-logo.svg).
  static const logoLight = Color(0xFFDCA673);
  static const logoMid = Color(0xFFB4692F);
  static const logoDark = Color(0xFF8C4F22);

  // Text
  static const textPrimary = Color(0xFF2B2118);
  // Both pass WCAG AA (4.5:1) on every light surface of the app; the old
  // #78716C and #A8A29E did not on sand and in hints (see the contrast test).
  static const textSecondary = Color(0xFF6B625B);
  static const textMuted = Color(0xFF6F665F);

  // Availability badges: available, low stock, sold out
  static const success = Color(0xFF3D6139);
  static const successContainer = Color(0xFFE3ECE1);
  static const warning = Color(0xFFB45309);
  static const warningContainer = Color(0xFFFEF3C7);
  static const error = Color(0xFFB91C1C);
  static const errorContainer = Color(0xFFFEF2F2);
}
