import 'package:material_ui/material_ui.dart';

/// Club colours (royal blue, red, white) and the shared UI palette.
abstract final class AppColors {
  /// Royal blue of the crest ring. White text always sits on top of it.
  static const blue = Color(0xFF0020D8);

  /// Darker blue for headers and pressed states.
  static const blueDark = Color(0xFF00137F);

  /// Red of the crest star. Used for highlights and badges, never for small
  /// text on blue.
  static const red = Color(0xFFE00000);

  static const white = Color(0xFFFFFFFF);
  static const background = Color(0xFFF4F6F9);
  static const border = Color(0xFFE3E8EE);
  static const text = Color(0xFF13202E);
  static const muted = Color(0xFF4A5868);
  static const success = Color(0xFF1B6E3A);
  static const danger = Color(0xFFB3261E);
  static const yellowCard = Color(0xFFF2C200);
  static const redCard = Color(0xFFD32F2F);
  static const neutral = Color(0xFF8A96A3);
}
