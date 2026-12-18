import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class AppColors {
  static const brand = Color(0xFF0B3D2E);
  static const accent = Color(0xFFC8F169);
  static const ink = Color(0xFF0F1A16);
  static const muted = Color(0xFF5B6B64);
  static const line = Color(0xFFE3E9E6);
  static const ground = Color(0xFFF5F7F6);
  static const crest = Color(0xFFE6EDE9);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.brand, primary: AppColors.brand, surface: Colors.white),
    scaffoldBackgroundColor: AppColors.ground,
  );
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);
  return base.copyWith(
    textTheme: text,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5DDD9))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5DDD9))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.brand, width: 2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: Color(0xFFD5DDD9)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

TextStyle display(double size, {Color? color, FontWeight weight = FontWeight.w800}) =>
    GoogleFonts.interTight(fontSize: size, fontWeight: weight, letterSpacing: -0.02 * size, color: color ?? AppColors.ink, height: 1.1);

/// Χρώματα ζωνών βαθμολογίας (άνοδος, μπαράζ, υποβιβασμός).
const zoneColors = {'up': Color(0xFF2E9E5B), 'barrage': Color(0xFFE0A100), 'down': Color(0xFFD64545)};
