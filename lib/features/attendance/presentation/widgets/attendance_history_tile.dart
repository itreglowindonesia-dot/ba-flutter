import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/attendance.dart';

/// Baris ringkas satu catatan absensi pada daftar riwayat.
class AttendanceHistoryTile extends StatelessWidget {
  const AttendanceHistoryTile({super.key, required this.item, this.onTap});

  final Attendance item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isCheckIn = item.isCheckIn;
    final color = isCheckIn ? scheme.primary : scheme.tertiary;

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(isCheckIn ? Icons.login : Icons.logout, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCheckIn ? 'Check-in' : 'Check-out',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.dateMedium(item.date)} · ${item.timeShort}',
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
          if (item.status.isNotEmpty) StatusBadge.fromStatus(item.status),
        ],
      ),
    );
  }
}
