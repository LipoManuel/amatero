/// A kind of kit the club hands out: "Αντιανεμικό", "Τσάντα", "Κάλτσες"…
/// The admin creates these (migration 0011).
class EquipmentItem {
  const EquipmentItem({
    required this.id,
    required this.name,
    this.description,
    this.archived = false,
  });

  final String id;
  final String name;

  /// Optional detail, e.g. "Μπλε, χειμερινό".
  final String? description;

  /// No longer handed out. Kept because some players still have it.
  final bool archived;
}

/// One hand-out: [memberId] received [quantity] × [itemId] on [givenOn].
class EquipmentIssue {
  const EquipmentIssue({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.memberId,
    required this.givenOn,
    this.quantity = 1,
    this.size,
    this.note,
    this.returnedOn,
  });

  final String id;
  final String itemId;
  final String itemName;
  final String memberId;
  final int quantity;

  /// Free text: "M", "XL", "42"…
  final String? size;
  final String? note;

  /// Date only.
  final DateTime givenOn;

  /// When the player gave it back, or null while they still have it.
  final DateTime? returnedOn;

  bool get isReturned => returnedOn != null;
}

/// The editable fields of a hand-out.
class EquipmentIssueInput {
  const EquipmentIssueInput({
    required this.itemId,
    required this.memberId,
    required this.givenOn,
    this.quantity = 1,
    this.size,
    this.note,
    this.returnedOn,
  });

  final String itemId;
  final String memberId;
  final DateTime givenOn;
  final int quantity;
  final String? size;
  final String? note;
  final DateTime? returnedOn;
}
