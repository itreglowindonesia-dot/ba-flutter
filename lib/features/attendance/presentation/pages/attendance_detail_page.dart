import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/attendance_repository.dart';
import '../../data/models/attendance.dart';

/// Detail satu catatan absensi (foto, lokasi, jam, status).
class AttendanceDetailPage extends StatefulWidget {
  const AttendanceDetailPage({super.key, required this.id});

  final int id;

  @override
  State<AttendanceDetailPage> createState() => _AttendanceDetailPageState();
}

class _AttendanceDetailPageState extends State<AttendanceDetailPage> {
  late Future<Attendance> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<AttendanceRepository>().detail(widget.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Absensi')),
      body: FutureBuilder<Attendance>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return EmptyState.error(
              message: 'Gagal memuat detail absensi.',
              onRetry: () => setState(() {
                _future = context.read<AttendanceRepository>().detail(widget.id);
              }),
            );
          }
          return _Content(data: snapshot.data!);
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.data});

  final Attendance data;

  Future<void> _openMaps(BuildContext context) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${data.latitude},${data.longitude}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      AppSnackbar.error(context, 'Tidak dapat membuka Google Maps.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Foto selfie.
        _PhotoView(url: data.photoUrl),
        const SizedBox(height: 16),
        // Jenis + status.
        Row(
          children: [
            StatusBadge(
              label: data.isCheckIn ? 'Check-in' : 'Check-out',
              tone: data.isCheckIn ? BadgeTone.success : BadgeTone.info,
              icon: data.isCheckIn ? Icons.login : Icons.logout,
            ),
            const SizedBox(width: 8),
            if (data.status.isNotEmpty) StatusBadge.fromStatus(data.status),
            if (data.lateMinutes > 0) ...[
              const SizedBox(width: 8),
              StatusBadge(
                label: 'Telat ${data.lateMinutes} mnt',
                tone: BadgeTone.warning,
                icon: Icons.timer_outlined,
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _row(context, Icons.calendar_today_outlined, 'Tanggal',
                    Formatters.dateFull(data.date)),
                _row(context, Icons.access_time, 'Jam', data.timeShort),
                _row(context, Icons.storefront_outlined, 'Outlet',
                    data.outlet?.name ?? '-'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Lokasi.
        Text('Lokasi',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            children: [
              Icon(Icons.location_on, color: scheme.primary, size: 40),
              const SizedBox(height: 8),
              Text(
                data.hasLocation
                    ? '${data.latitude}, ${data.longitude}'
                    : 'Lokasi tidak tersedia',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (data.hasLocation) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _openMaps(context),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Buka di Google Maps'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(
      BuildContext context, IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 14),
          Text(label, style: TextStyle(color: scheme.outline)),
          const Spacer(),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _PhotoView extends StatelessWidget {
  const _PhotoView({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 240,
        width: double.infinity,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        child: (url == null || url!.isEmpty)
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image_not_supported_outlined,
                      size: 48, color: scheme.outline),
                  const SizedBox(height: 8),
                  Text('Foto tidak tersedia',
                      style: TextStyle(color: scheme.outline)),
                ],
              )
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, error, _) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image_outlined,
                          size: 48, color: scheme.outline),
                      if (kDebugMode) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'Gagal memuat:\n$url',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: scheme.outline, fontSize: 11),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                loadingBuilder: (context, child, progress) =>
                    progress == null
                        ? child
                        : const Center(child: CircularProgressIndicator()),
              ),
      ),
    );
  }
}
