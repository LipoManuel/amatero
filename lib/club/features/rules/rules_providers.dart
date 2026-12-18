import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repository_providers.dart';
import '../auth/auth_controller.dart';

final ruleSectionsProvider = FutureProvider<List<RuleSection>>((ref) async {
  ref.watch(authControllerProvider.select((m) => m?.id));
  final sections = await ref.watch(rulesRepositoryProvider).fetchSections();
  return [...sections]..sort((a, b) => a.order.compareTo(b.order));
});

final rulesVersionProvider = FutureProvider<RulesVersion?>((ref) {
  ref.watch(authControllerProvider.select((m) => m?.id));
  return ref.watch(rulesRepositoryProvider).fetchCurrentVersion();
});

/// The signed-in member's acceptance of the current rules, if any.
final ruleAcceptanceProvider =
    AsyncNotifierProvider<RuleAcceptanceController, RuleAcceptance?>(
      RuleAcceptanceController.new,
    );

class RuleAcceptanceController extends AsyncNotifier<RuleAcceptance?> {
  @override
  Future<RuleAcceptance?> build() async {
    final memberId = ref.watch(authControllerProvider.select((m) => m?.id));
    if (memberId == null) return null;
    final version = await ref.watch(rulesVersionProvider.future);
    if (version == null) return null;
    return ref
        .watch(rulesRepositoryProvider)
        .fetchAcceptance(memberId: memberId, versionId: version.id);
  }

  Future<void> accept() async {
    final member = ref.read(authControllerProvider);
    final version = await ref.read(rulesVersionProvider.future);
    if (member == null || version == null) return;
    state = AsyncData(
      await ref
          .read(rulesRepositoryProvider)
          .accept(memberId: member.id, versionId: version.id),
    );
  }
}

/// True when the member accepted the current rules (or there are none),
/// false when they still must, null while loading or logged out.
final rulesAcceptedStatusProvider = Provider<bool?>((ref) {
  final member = ref.watch(authControllerProvider);
  if (member == null) return null;
  // A spectator can't accept (that is a write), and needn't.
  if (member.permissionLevel == PermissionLevel.spectator) return true;
  final version = ref.watch(rulesVersionProvider);
  final acceptance = ref.watch(ruleAcceptanceProvider);
  // While either reloads (e.g. right after login) the old values are stale:
  // the logged-out "no acceptance" would send everyone to the rules.
  if (version.isLoading || acceptance.isLoading) return null;
  // If the check itself fails, don't lock the member out of the app.
  if (version.hasError || acceptance.hasError) return true;
  if (!version.hasValue || !acceptance.hasValue) return null;
  if (version.value == null) return true;
  return acceptance.value?.versionId == version.value!.id;
});

/// Convenience for badges: accepted or not (false while loading).
final rulesAcceptedProvider = Provider<bool>(
  (ref) => ref.watch(rulesAcceptedStatusProvider) ?? false,
);
