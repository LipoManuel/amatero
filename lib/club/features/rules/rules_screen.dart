import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/permissions/permissions.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/context_ext.dart';
import '../../shared/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'rules_providers.dart';

class RulesScreen extends ConsumerStatefulWidget {
  const RulesScreen({super.key});

  @override
  ConsumerState<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends ConsumerState<RulesScreen> {
  var _checked = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = ref.watch(authControllerProvider);
    final version = ref.watch(rulesVersionProvider).value;
    // Sent here after login because the current rules aren't accepted yet.
    final gated = ref.watch(rulesAcceptedStatusProvider) == false;

    return Scaffold(
      appBar: AppBar(title: Text(l.teamRules)),
      body: AsyncValueView(
        value: ref.watch(ruleSectionsProvider),
        builder: (sections) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            if (gated) ...[
              _MustAcceptBanner(text: l.rulesMustAccept),
              const SizedBox(height: 12),
            ],
            if (version != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  l.rulesVersion(
                    version.version,
                    context.formatNumericDate(version.updatedAt),
                  ),
                  style: context.text.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            if (sections.isEmpty)
              EmptyNote(l.noRules)
            else
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < sections.length; i++) ...[
                      if (i > 0) const Divider(),
                      ExpansionTile(
                        shape: const Border(),
                        collapsedShape: const Border(),
                        title: Text(
                          '${sections[i].order}. ${sections[i].title}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        expandedAlignment: Alignment.centerLeft,
                        children: [Text(sections[i].body)],
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 20),
            if (version != null &&
                user != null &&
                user.can(AppAction.acceptRules))
              _AcceptanceBox(
                checked: _checked,
                onChecked: (v) => setState(() => _checked = v),
              ),
          ],
        ),
      ),
    );
  }
}

class _AcceptanceBox extends ConsumerWidget {
  const _AcceptanceBox({required this.checked, required this.onChecked});

  final bool checked;
  final ValueChanged<bool> onChecked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final accepted = ref.watch(rulesAcceptedProvider);
    final acceptance = ref.watch(ruleAcceptanceProvider).value;

    if (accepted && acceptance != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified_rounded, color: AppColors.success),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l.rulesAcceptedOn(
                  context.formatNumericDate(acceptance.acceptedAt),
                ),
                style: context.text.bodyMedium?.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return PaddedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: checked,
            onChanged: (v) => onChecked(v ?? false),
            title: Text(l.rulesAcceptCheckbox),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: checked
                ? () async {
                    await ref.read(ruleAcceptanceProvider.notifier).accept();
                    // Arrived through the after-login gate: continue to Home.
                    if (context.mounted && !context.canPop()) {
                      context.go(AppRoutes.home);
                    }
                  }
                : null,
            child: Text(l.rulesAcceptButton),
          ),
        ],
      ),
    );
  }
}

class _MustAcceptBanner extends StatelessWidget {
  const _MustAcceptBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.yellowCard.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.yellowCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.gavel_rounded, color: AppColors.text),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
