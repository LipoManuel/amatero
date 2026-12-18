import 'package:material_ui/material_ui.dart';

import '../../shared/context_ext.dart';
import '../../shared/widgets/crest.dart';
import '../theme/app_colors.dart';

/// Shown by release builds that were built without SUPABASE_URL /
/// SUPABASE_PUBLISHABLE_KEY. Release builds never fall back to mock data.
class ConfigMissingScreen extends StatelessWidget {
  const ConfigMissingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Crest(size: 72),
                const SizedBox(height: 20),
                const Icon(
                  Icons.settings_suggest_outlined,
                  size: 40,
                  color: AppColors.danger,
                ),
                const SizedBox(height: 12),
                Text(
                  l.configMissingTitle,
                  textAlign: TextAlign.center,
                  style: context.text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l.configMissingBody,
                  textAlign: TextAlign.center,
                  style: context.text.bodyMedium?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
