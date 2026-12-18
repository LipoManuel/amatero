import 'package:flutter/foundation.dart';
import 'package:amatero/config.dart';

/// The club area runs on Amatero's own Supabase project, so it shares the
/// signed-in session with the main site.
abstract final class Env {
  static const supabaseUrl = AppConfig.supabaseUrl;
  static const supabasePublishableKey = AppConfig.supabasePublishableKey;

  /// Release builds use Supabase. Debug runs and tests use the mock data,
  /// unless started with --dart-define=CLUB_LIVE=true.
  static bool get hasSupabase =>
      (kReleaseMode || const bool.fromEnvironment('CLUB_LIVE')) &&
      supabaseUrl.isNotEmpty &&
      supabasePublishableKey.isNotEmpty;
}
