import 'package:flutter/material.dart';

import '../../domain/entities/passkey_summary.dart' show PasskeySummary;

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
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF10b981),
          child: Icon(Icons.key, color: Colors.white),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                summary.label,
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
        subtitle: Text(
          'Created ${_format(summary.createdAt)}'
          '${summary.lastUsedAt != null ? ' · Used ${_format(summary.lastUsedAt!)}' : ''}',
          style: const TextStyle(fontSize: 12),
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
