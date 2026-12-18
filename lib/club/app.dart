import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/club_context.dart';
import 'core/config/config_missing_screen.dart';
import 'core/config/env.dart';
import 'core/locale/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'shared/widgets/spectator_frame.dart';

class ClubApp extends ConsumerWidget {
  /// [useGoogleFonts] is turned off in widget tests, which can't download
  /// the Commissioner font.
  const ClubApp({super.key, this.useGoogleFonts = true});

  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The colours follow the member's club: rebuild everything when the
    // club changes (sign-in, sign-out).
    return ValueListenableBuilder<ClubInfo?>(
      valueListenable: currentClub,
      builder: (context, club, _) => KeyedSubtree(
        key: ValueKey('${club?.id}-${club?.appColor}'),
        child: _app(context, ref),
      ),
    );
  }

  Widget _app(BuildContext context, WidgetRef ref) {
    final theme = AppTheme.light(useGoogleFonts: useGoogleFonts);
    final locale = ref.watch(localeProvider);
    String title(BuildContext context) => AppLocalizations.of(context).appTitle;

    // Release builds must be connected to Supabase; never show mock data.
    if (kReleaseMode && !Env.hasSupabase) {
      return MaterialApp(
        onGenerateTitle: title,
        debugShowCheckedModeBanner: false,
        theme: theme,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const ConfigMissingScreen(),
      );
    }

    return MaterialApp.router(
      onGenerateTitle: title,
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      scaffoldMessengerKey: rootMessengerKey,
      builder: (context, child) =>
          SpectatorFrame(child: child ?? const SizedBox.shrink()),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
