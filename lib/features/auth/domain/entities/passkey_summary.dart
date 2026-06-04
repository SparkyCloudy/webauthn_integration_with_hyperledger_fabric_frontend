class PasskeySummary {
  final String credentialId;
  final String label;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  final bool isCurrent;
  final String? aaguid;

  const PasskeySummary({
    required this.credentialId,
    required this.label,
    required this.createdAt,
    this.lastUsedAt,
    this.isCurrent = false,
    this.aaguid,
  });
}
