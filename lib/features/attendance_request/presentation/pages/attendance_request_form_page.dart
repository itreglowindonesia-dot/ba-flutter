import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../attendance/presentation/pages/camera_capture_page.dart';
import '../../data/attendance_request_repository.dart';
import '../bloc/attendance_request_form_bloc.dart';

/// Form buat pengajuan absensi (check-in / check-out / day-off).
class AttendanceRequestFormPage extends StatelessWidget {
  const AttendanceRequestFormPage({
    super.key,
    this.initialType,
    this.initialDate,
  });

  /// Prefill jenis pengajuan (mis. `check-out` dari banner koreksi).
  final String? initialType;

  /// Prefill tanggal (mis. tanggal absensi belum lengkap / kemarin).
  final DateTime? initialDate;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AttendanceRequestFormBloc(context.read<AttendanceRequestRepository>())
            ..add(const AttendanceRequestFormStarted()),
      child: _FormView(initialType: initialType, initialDate: initialDate),
    );
  }
}

class _FormView extends StatefulWidget {
  const _FormView({this.initialType, this.initialDate});

  final String? initialType;
  final DateTime? initialDate;

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  String _type = 'check-in';
  DateTime? _date;
  TimeOfDay? _time;
  NamedRef? _outlet;
  XFile? _photo;

  // Batas ukuran foto sesuai kontrak API (≤ 2 MB).
  static const _maxPhotoBytes = 2 * 1024 * 1024;

  bool get _isDayOff => _type == 'day-off';

  @override
  void initState() {
    super.initState();
    // Prefill dari banner peringatan dashboard (mis. koreksi check-out).
    final type = widget.initialType;
    if (type == 'check-in' || type == 'check-out' || type == 'day-off') {
      _type = type!;
    }
    _date = widget.initialDate;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    // Day-off boleh mengajukan tanggal ke depan (mis. bulan berikutnya);
    // check-in/check-out tidak boleh melebihi hari ini (before_or_equal:today).
    final lastDate = _isDayOff ? DateTime(now.year + 1, 12, 31) : now;
    final initial = _date ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(lastDate) ? lastDate : initial,
      firstDate: DateTime(2020),
      lastDate: lastDate,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _takePhoto() async {
    final file = await Navigator.of(context).push<XFile?>(
      MaterialPageRoute(builder: (_) => const CameraCapturePage()),
    );
    if (file == null || !mounted) return;
    if (await file.length() > _maxPhotoBytes) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Ukuran foto melebihi 2 MB. Coba lagi.');
      return;
    }
    setState(() => _photo = file);
  }

  String _timeApi(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_date == null) {
      AppSnackbar.error(context, 'Pilih tanggal terlebih dahulu.');
      return;
    }

    // Guard anti-duplikat: sudah ada pengajuan tipe & tanggal sama (pending/
    // approved). Server tetap menjadi penjaga utama, ini hanya cegah dini di UI.
    final formState = context.read<AttendanceRequestFormBloc>().state;
    if (formState.hasConflict(_type, _date!)) {
      AppSnackbar.error(
        context,
        'Sudah ada pengajuan ${_typeLabel(_type)} untuk tanggal '
        '${Formatters.dateMedium(_date)}.',
      );
      return;
    }

    if (!_isDayOff) {
      if (_time == null) {
        AppSnackbar.error(context, 'Pilih jam terlebih dahulu.');
        return;
      }
      if (_outlet == null) {
        AppSnackbar.error(context, 'Pilih outlet terlebih dahulu.');
        return;
      }
      if (_photo == null) {
        AppSnackbar.error(context, 'Ambil foto bukti terlebih dahulu.');
        return;
      }
    }

    context.read<AttendanceRequestFormBloc>().add(
          AttendanceRequestFormSubmitted(
            type: _type,
            reason: _reasonController.text.trim(),
            date: Formatters.apiDate(_date!),
            time: _isDayOff ? null : _timeApi(_time!),
            outlet: _isDayOff ? null : _outlet,
            photoPath: _isDayOff ? null : _photo?.path,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AttendanceRequestFormBloc, AttendanceRequestFormState>(
      listenWhen: (p, c) =>
          p.successMessage != c.successMessage ||
          p.errorMessage != c.errorMessage,
      listener: (context, state) {
        if (state.successMessage != null) {
          AppSnackbar.success(context, state.successMessage!);
          Navigator.of(context).pop(true); // beri tahu daftar untuk refresh
        } else if (state.errorMessage != null && !state.submitting) {
          AppSnackbar.error(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Buat Pengajuan')),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _label(context, 'Jenis Pengajuan'),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'check-in', label: Text('Check-in')),
                    ButtonSegment(value: 'check-out', label: Text('Check-out')),
                    ButtonSegment(value: 'day-off', label: Text('Day-off')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => setState(() {
                    _type = s.first;
                    // check-in/out tak boleh tanggal masa depan → reset bila perlu.
                    if (!_isDayOff &&
                        _date != null &&
                        _date!.isAfter(DateTime.now())) {
                      _date = null;
                    }
                  }),
                ),
                const SizedBox(height: 20),

                // Tanggal (selalu wajib).
                _PickerField(
                  label: 'Tanggal *',
                  icon: Icons.event_outlined,
                  value: _date == null
                      ? 'Pilih tanggal'
                      : Formatters.dateMedium(_date),
                  filled: _date != null,
                  onTap: _pickDate,
                ),

                // Peringatan bila sudah ada pengajuan tipe & tanggal yang sama.
                if (_date != null && state.hasConflict(_type, _date!))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _ConflictNotice(typeLabel: _typeLabel(_type)),
                  ),

                // Field khusus check-in / check-out.
                if (!_isDayOff) ...[
                  const SizedBox(height: 16),
                  _PickerField(
                    label: 'Jam *',
                    icon: Icons.schedule_outlined,
                    value: _time == null
                        ? 'Pilih jam'
                        : _time!.format(context),
                    filled: _time != null,
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'Outlet *'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<NamedRef>(
                    initialValue: _outlet,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.storefront_outlined),
                      hintText: 'Pilih outlet',
                    ),
                    items: state.outlets
                        .map((o) =>
                            DropdownMenuItem(value: o, child: Text(o.name)))
                        .toList(),
                    onChanged: state.refStatus == RefStatus.ready
                        ? (v) => setState(() => _outlet = v)
                        : null,
                  ),
                  if (state.refStatus == RefStatus.loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 6, left: 4),
                      child: Text('Memuat outlet...',
                          style: TextStyle(fontSize: 12)),
                    ),
                  const SizedBox(height: 16),
                  _label(context, 'Foto Bukti *  (maks. 2 MB)'),
                  const SizedBox(height: 8),
                  _PhotoPicker(photo: _photo, onTap: _takePhoto),
                ],

                const SizedBox(height: 16),
                AppTextField(
                  label: 'Alasan *',
                  controller: _reasonController,
                  hint: 'Jelaskan alasan pengajuan (min. 10 karakter)',
                  maxLines: 4,
                  maxLength: 255,
                  prefixIcon: Icons.notes_outlined,
                  validator: (v) =>
                      Validators.minLength(v, 10, field: 'Alasan'),
                ),
                const SizedBox(height: 8),

                PrimaryButton(
                  label: 'Kirim Pengajuan',
                  icon: Icons.send_outlined,
                  loading: state.submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _typeLabel(String t) => switch (t) {
        'check-in' => 'Check-in',
        'check-out' => 'Check-out',
        'day-off' => 'Day-off',
        _ => t,
      };

  Widget _label(BuildContext context, String text) => Text(
        text,
        style: Theme.of(context)
            .textTheme
            .labelLarge
            ?.copyWith(fontWeight: FontWeight.w600),
      );
}

/// Peringatan bahwa sudah ada pengajuan tipe & tanggal yang sama.
class _ConflictNotice extends StatelessWidget {
  const _ConflictNotice({required this.typeLabel});

  final String typeLabel;

  @override
  Widget build(BuildContext context) {
    const warning = Color(0xFFB26A00);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: warning, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sudah ada pengajuan $typeLabel untuk tanggal ini. '
              'Tidak bisa mengajukan lagi.',
              style: const TextStyle(
                fontSize: 12.5,
                color: warning,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Field tampak seperti input namun membuka picker (tanggal / jam) saat ditekan.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.icon,
    required this.value,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String value;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(prefixIcon: Icon(icon)),
            child: Text(
              value,
              style: TextStyle(
                color: filled ? scheme.onSurface : scheme.outline,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tombol pengambilan foto bukti dengan pratinjau.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.photo, required this.onTap});

  final XFile? photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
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
                  Icon(Icons.add_a_photo_outlined,
                      size: 36, color: scheme.outline),
                  const SizedBox(height: 8),
                  Text('Ketuk untuk mengambil foto',
                      style: TextStyle(color: scheme.outline)),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(photo!.path), fit: BoxFit.cover),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text('Ambil Ulang',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
