import 'package:material_ui/material_ui.dart';

import '../club_context.dart';

export '../club_context.dart' show ClubPalette;

/// Club colours (from the club's colours in Amatero) and the shared UI
/// palette. [blue] and [red] keep their old names but follow the club.
abstract final class AppColors {
  /// The club's main colour (from its colours in Amatero). White text
  /// always sits on top of it.
  static Color get blue => ClubPalette.current.primary;

  /// Darker shade for headers and pressed states.
  static Color get blueDark => ClubPalette.current.primaryDark;

  /// The club's second colour, for highlights and badges. Never used for
  /// small text on [blue].
  static Color get red => ClubPalette.current.accent;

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
