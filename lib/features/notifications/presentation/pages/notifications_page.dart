import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../data/models/app_notification.dart';
import '../bloc/notifications_bloc.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    // Selalu ambil data terbaru saat halaman dibuka (mis. setelah pengajuan
    // di-approve/ditolak), bukan hanya yang dimuat saat login.
    context.read<NotificationsBloc>().add(const NotificationsRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          BlocBuilder<NotificationsBloc, NotificationsState>(
            buildWhen: (p, c) => p.unreadCount != c.unreadCount,
            builder: (context, state) {
              if (state.unreadCount == 0) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => context
                    .read<NotificationsBloc>()
                    .add(const NotificationsMarkedAllRead()),
                child: const Text('Tandai dibaca'),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<NotificationsBloc, NotificationsState>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () async =>
                context.read<NotificationsBloc>().add(const NotificationsRequested()),
            child: switch (state.status) {
              NotificationsStatus.loading || NotificationsStatus.initial =>
                const ListLoadingShimmer(itemCount: 5),
              NotificationsStatus.failure when state.items.isEmpty =>
                _errorList(context, state.errorMessage),
              _ when state.items.isEmpty => _emptyList(context),
              _ => _list(state),
            },
          );
        },
      ),
    );
  }

  Widget _list(NotificationsState state) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: state.items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _NotificationTile(item: state.items[i]),
    );
  }

  Widget _emptyList(BuildContext context) => ListView(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: const EmptyState(
              title: 'Belum ada notifikasi',
              message: 'Pemberitahuan status pengajuan & lainnya akan tampil di sini.',
              icon: Icons.notifications_none,
            ),
          ),
        ],
      );

  Widget _errorList(BuildContext context, String? message) => ListView(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: EmptyState.error(
              message: message,
              onRetry: () => context
                  .read<NotificationsBloc>()
                  .add(const NotificationsRequested()),
            ),
          ),
        ],
      );
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final AppNotification item;

  /// Ubah tipe notifikasi (mis. "AttendanceRequestProcessed") jadi judul ramah.
  String get _title {
    switch (item.type) {
      case 'AttendanceRequestProcessed':
        if (item.isApproved) return 'Pengajuan Disetujui';
        if (item.isRejected) return 'Pengajuan Ditolak';
        return 'Pengajuan Absensi';
      case 'MissedAttendanceNotification':
        return item.reason == 'Tidak Check-out'
            ? 'Lupa Check-out'
            : 'Absensi Terlewat';
      case 'ReportReminder':
        return 'Pengingat Laporan';
      default:
        return 'Notifikasi';
    }
  }

  IconData get _icon {
    switch (item.type) {
      case 'AttendanceRequestProcessed':
        if (item.isApproved) return Icons.check_circle_outline;
        if (item.isRejected) return Icons.cancel_outlined;
        return Icons.assignment_turned_in_outlined;
      case 'MissedAttendanceNotification':
        return Icons.event_busy_outlined;
      case 'ReportReminder':
        return Icons.receipt_long_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  /// Warna aksen ikon: hijau jika pengajuan disetujui, merah jika ditolak,
  /// kuning untuk absensi terlewat, selain itu warna utama.
  Color _accent(ColorScheme scheme) {
    if (item.isApproved) return AppColors.success;
    if (item.isRejected) return AppColors.danger;
    if (item.isMissedAttendance) return AppColors.warning;
    return scheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unread = item.isUnread;
    final accent = _accent(scheme);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: unread
            ? scheme.primaryContainer.withValues(alpha: 0.28)
            : scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _title,
                        style: TextStyle(
                          fontWeight:
                              unread ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (unread)
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(item.message,
                    style: Theme.of(context).textTheme.bodyMedium),
                if (item.isMissedAttendance) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.hourglass_top, size: 14, color: accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Pengajuan koreksi otomatis dibuat — cek Pengajuan Absensi',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: accent, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  Formatters.relativeTime(item.createdAt),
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
    );
  }
}
