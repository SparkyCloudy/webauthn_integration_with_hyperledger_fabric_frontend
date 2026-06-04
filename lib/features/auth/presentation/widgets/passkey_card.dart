import 'package:flutter/material.dart';

import '../../domain/entities/passkey_summary.dart' show PasskeySummary;
import 'package:siakad_web/core/utils/aaguid_helper.dart' show AaguidHelper;
import 'data_uri_image.dart' show DataUriImage;

class PasskeyCard extends StatelessWidget {
  final PasskeySummary summary;
  final VoidCallback? onDelete;
  final VoidCallback? onRename;
  final bool deletionBlocked;

  const PasskeyCard({
    super.key,
    required this.summary,
    this.onDelete,
    this.onRename,
    this.deletionBlocked = false,
  });

  String _format(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final providerName = AaguidHelper.getProviderName(summary.aaguid);
    final iconDataUri = AaguidHelper.getIconDataUri(summary.aaguid);

    final displayLabel = summary.label.isNotEmpty ? summary.label : (providerName ?? 'Passkey');

    Widget leadingWidget;
    if (iconDataUri != null) {
      leadingWidget = Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: DataUriImage(dataUri: iconDataUri),
      );
    } else {
      leadingWidget = const CircleAvatar(
        backgroundColor: Color(0xFF10b981),
        child: Icon(Icons.key, color: Colors.white),
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: leadingWidget,
        title: Row(
          children: [
            Expanded(
              child: Text(
                displayLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (summary.isCurrent)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF10b981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'this device',
                  style: TextStyle(fontSize: 10, color: Color(0xFF059669)),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (providerName != null && providerName != summary.label && summary.label.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                providerName,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Created ${_format(summary.createdAt)}'
              '${summary.lastUsedAt != null ? ' · Used ${_format(summary.lastUsedAt!)}' : ''}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onRename != null)
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Rename passkey',
                onPressed: onRename,
              ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: deletionBlocked
                  ? 'Register a new device first'
                  : 'Delete passkey',
              onPressed: deletionBlocked ? null : onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
