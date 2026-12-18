class RuleSection {
  const RuleSection({
    this.id = '',
    required this.order,
    required this.title,
    required this.body,
  });

  final String id;
  final int order;
  final String title;
  final String body;
}

class RulesVersion {
  const RulesVersion({
    required this.id,
    required this.version,
    required this.updatedAt,
  });

  final String id;
  final String version;
  final DateTime updatedAt;
}

class RuleAcceptance {
  const RuleAcceptance({
    required this.memberId,
    required this.versionId,
    required this.acceptedAt,
  });

  final String memberId;
  final String versionId;
  final DateTime acceptedAt;
}
