import 'package:material_ui/material_ui.dart';

/// Every colour in AshuOS. Widgets read from here and never hardcode a colour.
abstract final class AppColors {
  // Surfaces, from furthest back to closest.
  static const background = Color(0xFF07110E);
  static const surfacePrimary = Color(0xFF0D1712);
  static const surfaceSecondary = Color(0xFF111B17);
  static const surfaceElevated = Color(0xFF192720);
  static const surfaceHover = Color(0xFF20352A);

  static const surfaces = [
    background,
    surfacePrimary,
    surfaceSecondary,
    surfaceElevated,
    surfaceHover,
  ];

  // Lines. [borderStrong] outlines controls such as text fields.
  static const border = Color(0xFF263A30);
  static const borderSubtle = Color(0xFF1B2B22);
  static const borderStrong = Color(0xFF6C8076);

  // Text. Each one reaches 4.5:1 on every surface above (ADR-002).
  static const textPrimary = Color(0xFFF6F4EE);
  static const textSecondary = Color(0xFFA1ADA5);
  static const textMuted = Color(0xFF8D9B92);

  // Emerald. [accentMuted] is for fills and charts, not for text (ADR-002).
  static const accent = Color(0xFF45D6A0);
  static const accentMuted = Color(0xFF398F70);
  static const accentBackground = Color(0xFF153B2D);
  static const accentForeground = Color(0xFF07110E);

  /// Paper, for the notes and the edges of photos on the vision board.
  static const paper = textPrimary;
  static const paperInk = background;

  /// Errors and destructive actions only.
  static const danger = Color(0xFFEB8A84);

  /// Significant achievements and special memories only.
  static const gold = Color(0xFFD8B866);
}
