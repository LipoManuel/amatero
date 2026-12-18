import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'data/models/member.dart';
import 'data/repositories/read_only_backend.dart';
import 'features/auth/auth_controller.dart';
import 'shared/widgets/spectator_frame.dart';

/// Run with Supabase:  flutter run --dart-define-from-file=env.json
/// Run on mock data:   flutter run
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // A spectator's write that no screen caught (e.g. a quick toggle): explain
  // it instead of failing silently.
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error is ReadOnlyFailure) {
      showReadOnlyNote();
      return true;
    }
    return false;
  };

  // Invite and reset links land on the site with "type=invite" /
  // "type=recovery" (implicit flow) or "?code=…" (PKCE flow, used by the
  // app's own password reset). Accounts are invite-only, so any of these
  // means the user must choose a password. Read the URL before Supabase
  // consumes it.
  final startUrl = Uri.base.toString();
  final needsPassword =
      startUrl.contains('type=invite') ||
      startUrl.contains('type=recovery') ||
      Uri.base.queryParameters.containsKey('code');

  Member? restored;
  if (Env.hasSupabase) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
      // Implicit flow: invite and reset links carry the session in the URL,
      // so they work in whichever browser opens the email (PKCE only works
      // in the browser that requested the link).
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.implicit,
      ),
    );
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      // A saved session: load the member before the first frame.
      final container = ProviderContainer();
      try {
        await container.read(authControllerProvider.notifier).refreshMember();
        restored = container.read(authControllerProvider);
      } catch (_) {
        // Offline or the profile is gone: start at the login screen.
      } finally {
        container.dispose();
      }
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        initialMemberProvider.overrideWithValue(restored),
        if (needsPassword && Env.hasSupabase)
          passwordSetupProvider.overrideWith(
            () => PasswordSetupController(true),
          ),
      ],
      child: const ClubApp(),
    ),
  );
}
