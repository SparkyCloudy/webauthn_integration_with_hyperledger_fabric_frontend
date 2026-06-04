// ignore_for_file: unused_element
import 'package:json_annotation/json_annotation.dart';

import '../../domain/entities/passkey_summary.dart' show PasskeySummary;

part 'passkey_summary_dto.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class PasskeySummaryDto {
  final String credentialId;
  final String label;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  @JsonKey(defaultValue: false)
  final bool isCurrent;
  final String? aaguid;

  PasskeySummaryDto({
    required this.credentialId,
    required this.label,
    required this.createdAt,
    this.lastUsedAt,
    this.isCurrent = false,
    this.aaguid,
  });

  factory PasskeySummaryDto.fromJson(Map<String, dynamic> json) {
    return PasskeySummaryDto(
      credentialId: json['credential_id'] as String,
      label: (json['device_label'] ?? json['label'] ?? '') as String,
      createdAt: DateTime.parse((json['created_at'] ?? DateTime.now().toIso8601String()) as String),
      lastUsedAt: json['last_used_at'] == null
          ? null
          : DateTime.parse(json['last_used_at'] as String),
      isCurrent: (json['is_current_device'] ?? json['is_current'] ?? false) as bool,
      aaguid: json['aaguid'] as String?,
    );
  }

  Map<String, dynamic> toJson() => _$PasskeySummaryDtoToJson(this);

  PasskeySummary toEntity() => PasskeySummary(
    credentialId: credentialId,
    label: label,
    createdAt: createdAt,
    lastUsedAt: lastUsedAt,
    isCurrent: isCurrent,
    aaguid: aaguid,
  );
}
