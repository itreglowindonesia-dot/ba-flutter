import 'dart:convert';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/location_helper.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/models/attendance_status.dart';
import '../bloc/attendance_bloc.dart';
import 'camera_capture_page.dart';

/// Form check-in / check-out: outlet (wajib saat check-in), selfie, GPS.
class AttendanceSubmitPage extends StatefulWidget {
  const AttendanceSubmitPage({super.key, required this.status});

  final AttendanceStatus status;

  @override
  State<AttendanceSubmitPage> createState() => _AttendanceSubmitPageState();
}

class _AttendanceSubmitPageState extends State<AttendanceSubmitPage> {
  NamedRef? _outlet;
  XFile? _photo;
  LatLng? _location;
  bool _locating = false;

  bool get _isCheckIn => widget.status.isCheckIn;

  @override
  void initState() {
    super.initState();
    // Saat check-out, outlet terkunci mengikuti outlet check-in (tak bisa dipilih
    // ulang). Saat check-in, user memilih sendiri.
    _outlet = _isCheckIn ? null : widget.status.checkInOutlet;
    _fetchLocation();
    // Langsung buka kamera saat halaman dibuka.
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeSelfie());
  }

  Future<void> _fetchLocation() async {
    setState(() => _locating = true);
    try {
      final loc = await LocationHelper.getCurrentPosition();
      if (!mounted) return;
      setState(() => _location = loc);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('ApiException(null): ', '');
      AppSnackbar.error(context, msg);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _takeSelfie() async {
    final file = await Navigator.of(context).push<XFile?>(
      MaterialPageRoute(builder: (_) => const CameraCapturePage()),
    );
    if (file != null && mounted) {
      setState(() => _photo = file);
    }
  }

  Future<void> _submit() async {
    if (_isCheckIn && _outlet == null) {
      AppSnackbar.error(context, 'Pilih outlet terlebih dahulu.');
      return;
    }
    if (_photo == null) {
      AppSnackbar.error(context, 'Ambil selfie terlebih dahulu.');
      return;
    }
    if (_location == null) {
      AppSnackbar.error(context, 'Lokasi belum tersedia. Coba ambil ulang.');
      return;
    }

    final bytes = await _photo!.readAsBytes();
    final base64Photo = base64Encode(bytes);

    if (!mounted) return;
    context.read<AttendanceBloc>().add(
      AttendanceSubmitted(
        type: widget.status.nextType,
        outletId: _outlet?.id,
        latitude: _location!.latStr,
        longitude: _location!.lngStr,
        photoBase64: base64Photo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return BlocConsumer<AttendanceBloc, AttendanceState>(
      listenWhen: (p, c) =>
          p.successMessage != c.successMessage ||
          p.errorMessage != c.errorMessage,
      listener: (context, state) {
        if (state.successMessage != null) {
          Navigator.of(
            context,
          ).pop(); // Kembali ke tab; snackbar tampil di sana.
        } else if (state.errorMessage != null && !state.submitting) {
          AppSnackbar.error(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: Text(_isCheckIn ? 'Check-in' : 'Check-out')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Selfie (lingkaran).
              Center(
                child: _SelfiePreview(photo: _photo, onTap: _takeSelfie),
              ),
              const SizedBox(height: 24),

              // Outlet.
              if (_isCheckIn) ...[
                Text(
                  'Outlet *',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<NamedRef>(
                  initialValue: _outlet,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.storefront_outlined),
                    hintText: 'Pilih outlet',
                  ),
                  items: widget.status.outlets
                      .map(
                        (o) => DropdownMenuItem(value: o, child: Text(o.name)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _outlet = v),
                ),
                const SizedBox(height: 24),
              ] else if (widget.status.checkInOutlet != null) ...[
                // Check-out: outlet terkunci mengikuti toko saat check-in.
                Text(
                  'Outlet',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                InputDecorator(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.storefront_outlined),
                    suffixIcon: Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: scheme.outline,
                    ),
                    filled: true,
                    fillColor: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.35,
                    ),
                  ),
                  child: Text(
                    widget.status.checkInOutlet!.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Toko mengikuti lokasi check-in dan tidak dapat diubah.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: scheme.outline),
                ),
                const SizedBox(height: 24),
              ],

              // Lokasi.
              Text(
                'Lokasi',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined, color: scheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _locating
                          ? const Text('Mengambil lokasi...')
                          : Text(
                              _location == null
                                  ? 'Lokasi belum tersedia'
                                  : '${_location!.latStr}, ${_location!.lngStr}',
                            ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _locating ? null : _fetchLocation,
                      tooltip: 'Ambil ulang lokasi',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              PrimaryButton(
                label: _isCheckIn ? 'Kirim Check-in' : 'Kirim Check-out',
                loading: state.submitting,
                onPressed: _submit,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SelfiePreview extends StatelessWidget {
  const _SelfiePreview({required this.photo, required this.onTap});

  final XFile? photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const size = 200.0;
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              border: Border.all(
                color: photo == null ? scheme.outlineVariant : scheme.primary,
                width: photo == null ? 1 : 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: photo == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 40,
                        color: scheme.outline,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Ketuk untuk\nmengambil selfie',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.outline),
                      ),
                    ],
                  )
                : Image.file(File(photo!.path), fit: BoxFit.cover),
          ),
        ),
        if (photo != null) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Ambil Ulang'),
          ),
        ],
      ],
    );
  }
}
