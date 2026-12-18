import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/locale/locale_provider.dart';
import '../../core/theme/app_colors.dart';
import '../context_ext.dart';

/// ΕΛ / EN switch. Use [onDark] on blue backgrounds.
class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key, this.onDark = false});

  final bool onDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider);
    final l = context.l10n;
    final options = [
      (LocaleController.greek, l.langEl),
      (LocaleController.english, l.langEn),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: onDark ? Colors.white54 : AppColors.border),
        color: onDark ? Colors.transparent : AppColors.white,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (locale, label) in options)
            _Option(
              label: label,
              selected: current.languageCode == locale.languageCode,
              onDark: onDark,
              onTap: () => ref.read(localeProvider.notifier).setLocale(locale),
            ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool onDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    if (selected) {
      background = onDark ? AppColors.white : AppColors.blue;
      foreground = onDark ? AppColors.blueDark : AppColors.white;
    } else {
      background = Colors.transparent;
      foreground = onDark ? Colors.white : AppColors.muted;
    }

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: context.text.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
