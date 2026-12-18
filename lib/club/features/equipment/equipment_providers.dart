import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/repository_providers.dart';
import '../auth/auth_controller.dart';

String? _userId(Ref ref) =>
    ref.watch(authControllerProvider.select((member) => member?.id));

/// Every kind of kit, archived ones included.
final equipmentItemsProvider = FutureProvider<List<EquipmentItem>>((ref) {
  _userId(ref);
  return ref.watch(equipmentRepositoryProvider).fetchEquipmentItems();
});

/// The hand-outs the signed-in member may see (own; coach/admin: all).
final equipmentIssuesProvider = FutureProvider<List<EquipmentIssue>>((ref) {
  _userId(ref);
  return ref.watch(equipmentRepositoryProvider).fetchEquipmentIssues();
});

final equipmentActionsProvider = Provider<EquipmentActions>(
  EquipmentActions.new,
);

/// Admin writes for the equipment area. Each one refreshes what it changed.
class EquipmentActions {
  EquipmentActions(this._ref);

  final Ref _ref;

  EquipmentRepository get _repo => _ref.read(equipmentRepositoryProvider);

  void _refresh() => _ref
    ..invalidate(equipmentItemsProvider)
    ..invalidate(equipmentIssuesProvider);

  Future<void> saveItem(EquipmentItem item) async {
    await _repo.saveEquipmentItem(item);
    _refresh();
  }

  /// Returns true when the item was archived instead of deleted.
  Future<bool> deleteOrArchiveItem(String id) async {
    final archived = await _repo.deleteOrArchiveEquipmentItem(id);
    _refresh();
    return archived;
  }

  Future<void> setItemArchived(String id, {required bool archived}) async {
    await _repo.setEquipmentItemArchived(id, archived: archived);
    _refresh();
  }

  Future<void> addIssues(List<EquipmentIssueInput> inputs) async {
    await _repo.addEquipmentIssues(inputs);
    _refresh();
  }

  Future<void> updateIssue(String id, EquipmentIssueInput input) async {
    await _repo.updateEquipmentIssue(id, input);
    _refresh();
  }

  Future<void> setReturned(String id, DateTime? returnedOn) async {
    await _repo.setEquipmentReturned(id, returnedOn);
    _refresh();
  }

  Future<void> deleteIssue(String id) async {
    await _repo.deleteEquipmentIssue(id);
    _refresh();
  }
}

// ---- Pure helpers ----

/// The hand-outs of [memberId], newest first.
List<EquipmentIssue> issuesOf(
  String memberId,
  Iterable<EquipmentIssue> issues,
) =>
    issues.where((e) => e.memberId == memberId).toList()
      ..sort((a, b) => b.givenOn.compareTo(a.givenOn));

/// "Τσάντα, Αντιανεμικό ×2" for what a member still has.
String heldSummary(Iterable<EquipmentIssue> issues) => [
  for (final e in issues)
    if (!e.isReturned)
      e.quantity > 1 ? '${e.itemName} ×${e.quantity}' : e.itemName,
].join(', ');

/// The members who appear in the equipment list: active players, plus
/// anyone else who has received something.
List<Member> equipmentMembers(
  Iterable<Member> members,
  Iterable<EquipmentIssue> issues,
) {
  final withKit = {for (final e in issues) e.memberId};
  return members.where((m) => m.isPlayer || withKit.contains(m.id)).toList()
    ..sort((a, b) {
      final an = a.shirtNumber, bn = b.shirtNumber;
      if (an != null && bn != null) return an.compareTo(bn);
      if (an != null) return -1;
      if (bn != null) return 1;
      return a.fullName.compareTo(b.fullName);
    });
}
