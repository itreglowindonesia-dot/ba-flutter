import 'dart:async';

import 'package:flutter/foundation.dart'; // untuk kDebugMode (panel tes notifikasi)
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/notifications/checkout_reminder_service.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../attendance_request/presentation/pages/attendance_request_page.dart';
import '../../../shell/presentation/active_tab_scope.dart';
import '../../data/attendance_reminder_scheduler.dart';
import '../../data/attendance_repository.dart';
import '../../data/models/attendance_status.dart';
import '../bloc/attendance_bloc.dart';
import '../bloc/attendance_history_bloc.dart';
import '../widgets/attendance_history_view.dart';
import 'attendance_submit_page.dart';

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<AttendanceRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              AttendanceBloc(repo, context.read<AttendanceReminderScheduler>())
                ..add(const AttendanceStatusRequested()),
        ),
        BlocProvider(
          create: (_) =>
              AttendanceHistoryBloc(repo)
                ..add(const AttendanceHistoryStarted()),
        ),
      ],
      // Saat user kembali ke tab Absensi (index 1), muat ulang status &
      // riwayat agar tidak menampilkan data basi tanpa perlu pull-to-refresh.
      child: RefreshOnVisible(
        branchIndex: 1,
        onVisible: (ctx) {
          ctx.read<AttendanceBloc>().add(const AttendanceStatusRequested());
          ctx.read<AttendanceHistoryBloc>().add(
            const AttendanceHistoryRefreshed(),
          );
        },
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: const [
              TabBar(
                tabs: [
                  Tab(text: 'Absensi', icon: Icon(Icons.fingerprint)),
                  Tab(text: 'Riwayat', icon: Icon(Icons.history)),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [_AttendanceView(), AttendanceHistoryView()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceView extends StatelessWidget {
  const _AttendanceView();

  void _openSubmit(BuildContext context, AttendanceStatus status) {
    final bloc = context.read<AttendanceBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: AttendanceSubmitPage(status: status),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AttendanceBloc, AttendanceState>(
      listenWhen: (p, c) => p.successMessage != c.successMessage,
      listener: (context, state) {
        if (state.successMessage != null) {
          AppSnackbar.success(context, state.successMessage!);
        }
      },
      builder: (context, state) {
        return RefreshIndicator(
          onRefresh: () async => context.read<AttendanceBloc>().add(
            const AttendanceStatusRequested(),
          ),
          child: switch (state.status) {
            AttendanceLoad.loading ||
            AttendanceLoad.initial => const ListLoadingShimmer(itemCount: 3),
            AttendanceLoad.failure when !state.hasData => ListView(
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.7,
                  child: EmptyState.error(
                    message: state.errorMessage,
                    onRetry: () => context.read<AttendanceBloc>().add(
                      const AttendanceStatusRequested(),
                    ),
                  ),
                ),
              ],
            ),
            _ => _StatusContent(
              status: state.data!,
              onAction: () => _openSubmit(context, state.data!),
            ),
          },
        );
      },
    );
  }
}

class _StatusContent extends StatelessWidget {
  const _StatusContent({required this.status, required this.onAction});

  final AttendanceStatus status;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isCheckIn = status.isCheckIn;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        // Kartu jenis absensi berikutnya.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [scheme.primary, scheme.primary.withValues(alpha: 0.78)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              Icon(
                isCheckIn ? Icons.login : Icons.logout,
                color: scheme.onPrimary,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                isCheckIn ? 'Saatnya Check-in' : 'Saatnya Check-out',
                style: TextStyle(
                  color: scheme.onPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                status.isDayOff
                    ? 'Hari ini hari libur.'
                    : 'Lakukan absensi dengan selfie & lokasi.',
                style: TextStyle(
                  color: scheme.onPrimary.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Info jam kerja.
        _InfoRow(
          icon: Icons.schedule,
          label: 'Jam Absensi',
          value: '${status.window.start} - ${status.window.end}',
        ),
        _InfoRow(
          icon: Icons.timelapse,
          label: 'Minimum Jam Kerja',
          value: '${status.minimumWorkHours} jam',
        ),
        _InfoRow(
          icon: Icons.event_available_outlined,
          label: 'Hari Kerja',
          value: status.isWorkingDay ? 'Ya' : 'Tidak',
        ),
        // Info check-out: kapan tersedia + sisa waktu (saat sudah check-in).
        if (!isCheckIn && status.checkoutAvailableAt != null)
          _InfoRow(
            icon: Icons.lock_clock_outlined,
            label: 'Check-out Tersedia',
            value: status.checkoutAvailableAt!,
          ),
        if (!isCheckIn && status.remainingMinutes > 0)
          _InfoRow(
            icon: Icons.hourglass_bottom,
            label: 'Sisa Waktu',
            trailing: _CountdownText(
              target: status.checkInAt?.add(
                Duration(hours: status.minimumWorkHours),
              ),
              remainingMinutes: status.remainingMinutes,
              availableAt: status.checkoutAvailableAt,
              onFinished: () => context.read<AttendanceBloc>().add(
                const AttendanceStatusRequested(),
              ),
            ),
          ),
        const SizedBox(height: 24),
        if (!status.canCheck && status.effectiveBlockReason != null)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: scheme.errorContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: scheme.error, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  // Blokir karena minimum jam kerja → tampilkan hitung-mundur
                  // (di-generate lokal). Alasan blokir lain tampil apa adanya.
                  child: (!isCheckIn && status.remainingMinutes > 0)
                      ? _CountdownText(
                          target: status.checkInAt?.add(
                            Duration(hours: status.minimumWorkHours),
                          ),
                          remainingMinutes: status.remainingMinutes,
                          availableAt: status.checkoutAvailableAt,
                          builder: (d) => Text(
                            'Belum mencapai minimal '
                            '${status.minimumWorkHours} jam kerja. '
                            'Sisa waktu: ${_verboseRemaining(d)}.',
                            style: TextStyle(color: scheme.onErrorContainer),
                          ),
                        )
                      : Text(
                          status.effectiveBlockReason!,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                ),
              ],
            ),
          ),
        PrimaryButton(
          label: isCheckIn ? 'Check-in Sekarang' : 'Check-out Sekarang',
          icon: Icons.camera_alt_outlined,
          onPressed: status.canCheck ? onAction : null,
        ),
        const SizedBox(height: 12),
        // Terlewat absen? Ajukan absensi manual / day-off.
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AttendanceRequestPage()),
          ),
          icon: const Icon(Icons.assignment_outlined),
          label: const Text('Pengajuan Absensi'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        // Panel uji notifikasi lokal — hanya tampil di mode debug
        // (`flutter run`), tidak ikut di APK rilis.
        if (kDebugMode) ...[
          const SizedBox(height: 12),
          const _NotifTestPanel(),
        ],
      ],
    );
  }
}

/// Panel debug untuk menguji tiga jenis notifikasi lokal absensi.
/// Setiap tombol menjadwalkan notifikasi ~10 detik dari sekarang, sehingga
/// bisa dites walau aplikasi ditutup/di-background.
class _NotifTestPanel extends StatelessWidget {
  const _NotifTestPanel();

  Future<void> _run(
    BuildContext context,
    String label,
    Future<void> Function(CheckoutReminderService svc) action,
  ) async {
    final svc = context.read<CheckoutReminderService>();
    try {
      await svc.requestPermissions();
      await action(svc);
      if (context.mounted) {
        AppSnackbar.success(
          context,
          '$label dijadwalkan ~10 detik lagi. Boleh tutup app.',
        );
      }
    } catch (e) {
      // Tampilkan error agar kegagalan penjadwalan (izin/exact alarm) kelihatan
      // saat diagnosis di APK rilis, bukan ditelan diam-diam.
      if (context.mounted) {
        AppSnackbar.error(context, 'Gagal menjadwalkan: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.bug_report_outlined, size: 18, color: scheme.outline),
              const SizedBox(width: 8),
              Text(
                'Uji Notifikasi (debug)',
                style: TextStyle(
                  color: scheme.outline,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _run(
              context,
              'Tes pengingat check-in',
              (s) => s.scheduleTestCheckIn(),
            ),
            icon: const Icon(Icons.login),
            label: const Text('Tes Pengingat Check-in'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _run(
              context,
              'Tes check-out siap',
              (s) => s.scheduleTestCheckoutAvailable(),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Tes Check-out Sudah Bisa'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () =>
                _run(context, 'Tes notifikasi', (s) => s.scheduleTest()),
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Tes Notifikasi Umum (15 dtk)'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    this.value,
    this.trailing,
  }) : assert(value != null || trailing != null);

  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 14),
          Text(label, style: TextStyle(color: scheme.outline)),
          const Spacer(),
          trailing ??
              Text(value!, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Teks hitung-mundur sisa waktu sebelum check-out diizinkan.
///
/// Berdetak tiap detik. Target dihitung dari [availableAt] (jam `HH:MM`) bila
/// tersedia, jika tidak dari [remainingMinutes]. Saat habis, [onFinished]
/// dipanggil sekali (untuk me-refresh status agar tombol check-out terbuka).
class _CountdownText extends StatefulWidget {
  const _CountdownText({
    required this.remainingMinutes,
    this.target,
    this.availableAt,
    this.onFinished,
    this.builder,
  });

  /// Jam target check-out absolut (presisi detik). Diutamakan bila ada.
  final DateTime? target;
  final int remainingMinutes;
  final String? availableAt;
  final VoidCallback? onFinished;

  /// Render kustom sisa waktu. Bila null, tampil sebagai `HH:MM:SS`.
  final Widget Function(Duration remaining)? builder;

  @override
  State<_CountdownText> createState() => _CountdownTextState();
}

class _CountdownTextState extends State<_CountdownText> {
  Timer? _timer;
  late Duration _remaining;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(_CountdownText old) {
    super.didUpdateWidget(old);
    // Status di-refetch (nilai baru) → mulai ulang hitung-mundur.
    if (old.target != widget.target ||
        old.remainingMinutes != widget.remainingMinutes ||
        old.availableAt != widget.availableAt) {
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    _finished = false;
    _remaining = _initialRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  /// Hitung sisa awal: utamakan [target] absolut (presisi detik), lalu jam
  /// [availableAt], terakhir [remainingMinutes]. Anchor absolut menjaga akurasi
  /// walau widget di-rebuild / app dibuka-tutup.
  Duration _initialRemaining() {
    final target = widget.target;
    if (target != null) {
      final diff = target.difference(DateTime.now());
      if (diff > Duration.zero) return diff;
      return Duration.zero;
    }

    final at = widget.availableAt;
    if (at != null) {
      final parts = at.split(':');
      if (parts.length >= 2) {
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h != null && m != null) {
          final now = DateTime.now();
          final target = DateTime(now.year, now.month, now.day, h, m);
          final diff = target.difference(now);
          if (diff > Duration.zero) return diff;
        }
      }
    }
    return Duration(minutes: widget.remainingMinutes);
  }

  void _tick() {
    final next = _remaining - const Duration(seconds: 1);
    if (next <= Duration.zero) {
      _timer?.cancel();
      if (mounted) setState(() => _remaining = Duration.zero);
      if (!_finished) {
        _finished = true;
        widget.onFinished?.call();
      }
    } else {
      if (mounted) setState(() => _remaining = next);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _format(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.builder != null) return widget.builder!(_remaining);
    return Text(
      _format(_remaining),
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Sisa durasi dalam kata, mis. "9 jam 13 menit 5 detik" (selalu sertakan
/// detik agar terlihat berdetak).
String _verboseRemaining(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  final parts = <String>[];
  if (h > 0) parts.add('$h jam');
  if (m > 0) parts.add('$m menit');
  parts.add('$s detik');
  return parts.join(' ');
}
