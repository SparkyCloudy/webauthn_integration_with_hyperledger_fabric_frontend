// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'passkey_summary_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$PasskeySummaryDtoToJson(PasskeySummaryDto instance) =>
    <String, dynamic>{
      'credential_id': instance.credentialId,
      'label': instance.label,
      'created_at': instance.createdAt.toIso8601String(),
      'last_used_at': instance.lastUsedAt?.toIso8601String(),
      'is_current': instance.isCurrent,
      'aaguid': instance.aaguid,
    };
