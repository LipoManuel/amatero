import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/member.dart';
import '../../features/auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';

/// The app's [ScaffoldMessenger], so a refused write can be explained even
/// when the screen that tried it doesn't catch the error.
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Tells a spectator that nothing they change is saved. Called for refused
/// writes that no screen caught (see main.dart).
void showReadOnlyNote() {
  final messenger = rootMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(messenger.context).spectatorReadOnly),
      ),
    );
}

/// Wraps every screen. For a spectator (read-only demo account) it adds a
/// strip at the top saying that this is view-only; for everyone else it
/// shows [child] as is.
class SpectatorFrame extends ConsumerWidget {
  const SpectatorFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spectator = ref.watch(
      authControllerProvider.select(
        (m) => m?.permissionLevel == PermissionLevel.spectator,
      ),
    );
    if (!spectator) return child;

    return Column(
      children: [
        Material(
          key: const Key('spectatorBanner'),
          color: AppColors.blueDark,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.visibility_outlined,
                    size: 16,
                    color: AppColors.white,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      AppLocalizations.of(context).spectatorBanner,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
