import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../attendance/data/attendance_repository.dart';
import '../../../attendance_request/presentation/pages/attendance_request_page.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../shell/presentation/active_tab_scope.dart';
import '../../data/models/dashboard_summary.dart';
import '../bloc/dashboard_bloc.dart';
import '../widgets/attendance_status_card.dart';
import '../widgets/greeting_card.dart';
import '../widgets/metric_card.dart';
import '../widgets/recent_report_tile.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Muat ulang ringkasan saat user kembali ke tab Dashboard (index 0).
    return RefreshOnVisible(
      branchIndex: 0,
      onVisible: (ctx) =>
          ctx.read<DashboardBloc>().add(const DashboardRefreshRequested()),
      child: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<DashboardBloc>().add(
                const DashboardRefreshRequested(),
              );
            },
            child: switch (state.status) {
              DashboardStatus.loading ||
              DashboardStatus.initial => const _DashboardLoading(),
              DashboardStatus.failure when !state.hasData => _DashboardError(
                message: state.errorMessage,
                onRetry: () => context.read<DashboardBloc>().add(
                  const DashboardLoadRequested(),
                ),
              ),
              _ => _DashboardContent(summary: state.summary!),
            },
          );
        },
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Cue in-app (SnackBar) saat absensi sudah bisa dilakukan — tak terlihat
        // di layout (SizedBox), hanya memicu SnackBar sekali saat dashboard buka.
        const _AttendanceCue(),
        GreetingCard(
          // Nama & foto tidak ada di /dashboard → ambil dari user yang login.
          name: context.select((AuthBloc b) => b.state.user?.name) ?? 'BA',
          photoUrl: context.select((AuthBloc b) => b.state.user?.photoUrl),
        ),
        const SizedBox(height: 16),
        if (summary.alerts.hasAny) ...[
          _AttendanceAlerts(alerts: summary.alerts),
          const SizedBox(height: 16),
        ],
        _OutletInfoCard(
          // Distributor: utamakan dari /me/distributor, fallback ke user login.
          distributorName:
              summary.distributor?.name ??
              context.select((AuthBloc b) => b.state.user?.distributor?.name) ??
              '-',
          // RBS & KAM: utamakan dari /dashboard, fallback ke user login.
          rbsName:
              summary.rbsName ??
              context.select((AuthBloc b) => b.state.user?.rbsName),
          kamName:
              summary.kamName ??
              context.select((AuthBloc b) => b.state.user?.kamName),
          outlets: summary.outlets.map((o) => o.name).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: MetricCard(
                icon: Icons.description_outlined,
                label: 'Total Laporan Saya',
                value: '${summary.totalReportsMonth}',
                color: AppColors.info,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricCard(
                icon: Icons.payments_outlined,
                label: 'Total Sell Out Saya',
                value: Formatters.rupiah(summary.totalSellOutMonth),
                color: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AttendanceStatusCard(
          status: summary.attendanceToday,
          onAction: () => context.go(AppRoutes.attendance),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Laporan Terbaru',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutes.reports),
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (summary.recentReports.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: EmptyState(
              title: 'Belum ada laporan',
              message: 'Laporan penjualan terbaru akan tampil di sini.',
              icon: Icons.receipt_long_outlined,
            ),
          )
        else
          ...summary.recentReports.map(
            (r) => RecentReportTile(
              report: r,
              onTap: () => context.go(AppRoutes.reports),
            ),
          ),
      ],
    );
  }
}

/// Memicu SnackBar sekali saat dashboard dibuka bila absensi sudah bisa
/// dilakukan (check-in/check-out). Mengambil [AttendanceStatus] asli via
/// [AttendanceRepository] karena ringkasan dashboard tak memuat info kelayakan
/// (jam kerja/window). Tidak menempati ruang di layout.
class _AttendanceCue extends StatefulWidget {
  const _AttendanceCue();

  @override
  State<_AttendanceCue> createState() => _AttendanceCueState();
}

class _AttendanceCueState extends State<_AttendanceCue> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    try {
      final status = await context.read<AttendanceRepository>().getStatus();
      if (!mounted || !status.canCheck) return;
      AppSnackbar.info(
        context,
        status.isCheckIn
            ? 'Absensi sudah dibuka — silakan check-in.'
            : 'Anda sudah bisa check-out sekarang.',
      );
    } catch (_) {
      // Abaikan — cue opsional, tidak boleh mengganggu dashboard.
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Kartu info Distributor & daftar Toko/outlet milik BA.
class _OutletInfoCard extends StatelessWidget {
  const _OutletInfoCard({
    required this.distributorName,
    required this.outlets,
    this.rbsName,
    this.kamName,
  });

  final String distributorName;
  final String? rbsName;
  final String? kamName;
  final List<String> outlets;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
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
              Icon(Icons.business_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                'Distributor',
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: scheme.outline),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Text(
              distributorName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          if (rbsName != null && rbsName!.isNotEmpty)
            _person(
              context,
              Icons.supervisor_account_outlined,
              'RBS',
              rbsName!,
            ),
          if (kamName != null && kamName!.isNotEmpty)
            _person(context, Icons.account_circle_outlined, 'KAM', kamName!),
          const Divider(height: 22),
          Row(
            children: [
              Icon(Icons.storefront_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                'Toko',
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: scheme.outline),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (outlets.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Text('-', style: Theme.of(context).textTheme.bodyMedium),
            )
          else
            ...outlets.map(
              (name) => Padding(
                padding: const EdgeInsets.only(left: 26, bottom: 4),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Baris label + nama (RBS/KAM) dengan pemisah di atasnya.
  Widget _person(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 22),
        Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: scheme.outline),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 26),
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
      ],
    );
  }
}

/// Banner peringatan absensi (alerts). Karena sistem otomatis membuat
/// pengajuan koreksi (lihat `MissedAttendanceNotification`), banner hanya
/// menampilkan status "sedang diproses" + link lihat pengajuan — bukan tombol
/// ajukan (agar tidak dobel pengajuan).
class _AttendanceAlerts extends StatelessWidget {
  const _AttendanceAlerts({required this.alerts});

  final AttendanceAlerts alerts;

  Future<void> _openRequests(BuildContext context) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AttendanceRequestPage()));
    if (context.mounted) {
      context.read<DashboardBloc>().add(const DashboardRefreshRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final inc = alerts.incompleteAttendance;
    return Column(
      children: [
        if (inc != null)
          _AlertBanner(
            color: AppColors.warning,
            icon: Icons.error_outline,
            title: 'Absensi Belum Lengkap',
            message:
                'Anda check-in ${Formatters.dateMedium(inc.date)} pukul ${inc.timeShort} '
                'tapi belum check-out.',
            onView: () => _openRequests(context),
          ),
        if (inc != null && alerts.missingAttendanceYesterday)
          const SizedBox(height: 12),
        if (alerts.missingAttendanceYesterday)
          _AlertBanner(
            color: AppColors.danger,
            icon: Icons.warning_amber_rounded,
            title: 'Tidak Ada Data Absensi!',
            message: 'Kemarin Anda tidak melakukan absensi (Alpha).',
            onView: () => _openRequests(context),
          ),
      ],
    );
  }
}

/// Kartu banner peringatan generik: pesan + status "sedang diproses" + link
/// melihat pengajuan koreksi yang dibuat otomatis oleh sistem.
class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.color,
    required this.icon,
    required this.title,
    required this.message,
    required this.onView,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(message, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              // Pengajuan koreksi dibuat otomatis oleh sistem.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.hourglass_top, size: 14, color: color),
                    const SizedBox(width: 4),
                    Text(
                      'Koreksi sedang diproses',
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onView,
                child: const Text('Lihat Pengajuan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const ShimmerBox(height: 120, radius: 20),
          const SizedBox(height: 16),
          Row(
            children: const [
              Expanded(child: ShimmerBox(height: 110, radius: 16)),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 110, radius: 16)),
            ],
          ),
          const SizedBox(height: 16),
          const ShimmerBox(height: 130, radius: 16),
          const SizedBox(height: 24),
          const ShimmerBox(height: 20, width: 160),
          const SizedBox(height: 16),
          for (var i = 0; i < 4; i++) ...[
            const ShimmerBox(height: 56, radius: 12),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // Dibungkus ListView agar pull-to-refresh tetap berfungsi saat error.
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: EmptyState.error(
            message: message ?? 'Gagal memuat dashboard.',
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}
