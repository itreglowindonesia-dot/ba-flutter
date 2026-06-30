import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/dashboard_summary.dart';

/// Kartu status absensi hari ini dengan CTA ke halaman absensi.
class AttendanceStatusCard extends StatelessWidget {
  const AttendanceStatusCard({
    super.key,
    required this.status,
    required this.onAction,
  });

  final AttendanceToday status;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (IconData icon, Color color, String title, String subtitle, String? cta) =
        _resolve();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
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
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.outline),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (cta != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: onAction,
                icon: Icon(status.checkedIn
                    ? Icons.logout
                    : Icons.login),
                label: Text(cta),
              ),
            ),
          ],
        ],
      ),
    );
  }

  (IconData, Color, String, String, String?) _resolve() {
    if (status.isDayOff) {
      return (
        Icons.beach_access_outlined,
        AppColors.info,
        'Hari Libur',
        'Anda tidak perlu absen hari ini.',
        null,
      );
    }
    if (status.checkedIn && status.checkedOut) {
      return (
        Icons.task_alt,
        AppColors.success,
        'Absensi Selesai',
        'Check-in & check-out hari ini sudah tercatat.',
        null,
      );
    }
    if (status.checkedIn) {
      return (
        Icons.timelapse,
        AppColors.warning,
        'Sedang Bekerja',
        'Sudah check-in · belum check-out.',
        'Check-out Sekarang',
      );
    }
    return (
      Icons.fingerprint,
      AppColors.danger,
      'Belum Check-in',
      'Anda belum melakukan absensi hari ini.',
      'Check-in Sekarang',
    );
  }
}
