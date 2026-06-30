import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/attendance_request.dart';

/// Kartu satu pengajuan absensi: tipe, tanggal, alasan, status & catatan admin.
class AttendanceRequestTile extends StatelessWidget {
  const AttendanceRequestTile({super.key, required this.item});

  final AttendanceRequest item;

  IconData get _icon => switch (item.type) {
        'check-in' => Icons.login,
        'check-out' => Icons.logout,
        'day-off' => Icons.beach_access_outlined,
        _ => Icons.event_note_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = item.isDayOff ? scheme.tertiary : scheme.primary;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.typeLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.isDayOff
                          ? Formatters.dateMedium(item.date)
                          : '${Formatters.dateMedium(item.date)} · ${item.timeShort}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.outline),
                    ),
                    if (item.outlet != null)
                      Text(
                        item.outlet!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.outline),
                      ),
                  ],
                ),
              ),
              StatusBadge.fromStatus(item.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.reason,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (item.adminNote != null && item.adminNote!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.sticky_note_2_outlined,
                      size: 16, color: scheme.outline),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Catatan admin: ${item.adminNote}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
