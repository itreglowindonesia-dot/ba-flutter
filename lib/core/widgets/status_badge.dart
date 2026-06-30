import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum BadgeTone { success, warning, danger, info, neutral }

/// Label status berwarna (pending/approved/rejected, present, dll).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.neutral,
    this.icon,
  });

  final String label;
  final BadgeTone tone;
  final IconData? icon;

  /// Bangun badge dari string status umum API.
  factory StatusBadge.fromStatus(String status) {
    final s = status.toLowerCase();
    final (BadgeTone tone, IconData icon) = switch (s) {
      'approved' || 'present' || 'success' || 'active' => (
          BadgeTone.success,
          Icons.check_circle_outline
        ),
      'pending' || 'late' => (BadgeTone.warning, Icons.hourglass_bottom),
      'rejected' || 'absent' || 'failed' => (
          BadgeTone.danger,
          Icons.cancel_outlined
        ),
      _ => (BadgeTone.neutral, Icons.info_outline),
    };
    return StatusBadge(label: _capitalize(status), tone: tone, icon: icon);
  }

  static String _capitalize(String v) =>
      v.isEmpty ? v : v[0].toUpperCase() + v.substring(1);

  Color get _color => switch (tone) {
        BadgeTone.success => AppColors.success,
        BadgeTone.warning => AppColors.warning,
        BadgeTone.danger => AppColors.danger,
        BadgeTone.info => AppColors.info,
        BadgeTone.neutral => Colors.blueGrey,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: _color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: _color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
