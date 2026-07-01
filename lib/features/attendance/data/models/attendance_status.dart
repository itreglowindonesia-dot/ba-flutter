import '../../../../core/models/named_ref.dart';

/// Jendela jam absensi (jam mulai–selesai).
class AttendanceWindow {
  final String start;
  final String end;

  const AttendanceWindow({this.start = '-', this.end = '-'});

  factory AttendanceWindow.fromJson(Map<String, dynamic> json) =>
      AttendanceWindow(
        start: json['start'] as String? ?? '-',
        end: json['end'] as String? ?? '-',
      );
}

/// State tombol absensi hari ini (`GET /attendance/status`).
class AttendanceStatus {
  final bool isWorkingDay;
  final bool isDayOff;

  /// Jenis absensi berikutnya: `check-in` atau `check-out`.
  final String nextType;
  final bool canSubmit;
  final String? blockReason;
  final AttendanceWindow window;
  final int minimumWorkHours;

  /// Sisa menit sebelum check-out diizinkan (0 bila sudah boleh / tidak relevan).
  final int remainingMinutes;

  /// Jam (`HH:MM`) saat check-out mulai diizinkan; null bila belum check-in.
  final String? checkoutAvailableAt;

  /// Waktu check-in sebenarnya (dari catatan lokal), untuk jangkar hitung-mundur
  /// presisi detik. Null bila tidak ada catatan lokal.
  final DateTime? checkInAt;

  /// Outlet tempat user check-in hari ini (dari riwayat). Dipakai saat check-out
  /// agar toko terkunci mengikuti toko check-in. Null bila belum check-in.
  final NamedRef? checkInOutlet;

  final List<NamedRef> outlets;

  const AttendanceStatus({
    this.isWorkingDay = true,
    this.isDayOff = false,
    this.nextType = 'check-in',
    this.canSubmit = false,
    this.blockReason,
    this.window = const AttendanceWindow(),
    this.minimumWorkHours = 0,
    this.remainingMinutes = 0,
    this.checkoutAvailableAt,
    this.checkInAt,
    this.checkInOutlet,
    this.outlets = const [],
  });

  bool get isCheckIn => nextType == 'check-in';

  /// Boleh absen: server mengizinkan DAN hari ini bukan hari libur / hari kerja.
  /// Guard sisi klien agar day-off tetap terblokir walau server keliru mengirim
  /// `can_submit = true`.
  bool get canCheck => canSubmit && !isDayOff && isWorkingDay;

  /// Alasan blokir yang selalu terisi saat tidak boleh absen — pakai pesan
  /// day-off/hari kerja bila server tidak memberi `block_reason`.
  String? get effectiveBlockReason {
    if (canCheck) return null;
    if (blockReason != null) return blockReason;
    if (isDayOff) return 'Hari ini hari libur, tidak perlu absen.';
    if (!isWorkingDay) return 'Hari ini bukan hari kerja.';
    return null;
  }

  AttendanceStatus copyWith({
    bool? canSubmit,
    String? blockReason,
    int? remainingMinutes,
    String? checkoutAvailableAt,
    DateTime? checkInAt,
    NamedRef? checkInOutlet,
  }) => AttendanceStatus(
    isWorkingDay: isWorkingDay,
    isDayOff: isDayOff,
    nextType: nextType,
    canSubmit: canSubmit ?? this.canSubmit,
    blockReason: blockReason ?? this.blockReason,
    window: window,
    minimumWorkHours: minimumWorkHours,
    remainingMinutes: remainingMinutes ?? this.remainingMinutes,
    checkoutAvailableAt: checkoutAvailableAt ?? this.checkoutAvailableAt,
    checkInAt: checkInAt ?? this.checkInAt,
    checkInOutlet: checkInOutlet ?? this.checkInOutlet,
    outlets: outlets,
  );

  /// Sisa waktu check-out dalam format ramah, mis. "2 jam 15 menit".
  String get remainingLabel {
    if (remainingMinutes <= 0) return '-';
    final h = remainingMinutes ~/ 60;
    final m = remainingMinutes % 60;
    if (h > 0 && m > 0) return '$h jam $m menit';
    if (h > 0) return '$h jam';
    return '$m menit';
  }

  factory AttendanceStatus.fromJson(Map<String, dynamic> json) {
    final outlets = json['outlets'];
    return AttendanceStatus(
      isWorkingDay: json['is_working_day'] == true,
      isDayOff: json['is_day_off'] == true,
      nextType: json['next_type'] as String? ?? 'check-in',
      canSubmit: json['can_submit'] == true,
      blockReason: json['block_reason'] as String?,
      window: json['attendance_window'] is Map<String, dynamic>
          ? AttendanceWindow.fromJson(
              json['attendance_window'] as Map<String, dynamic>,
            )
          : const AttendanceWindow(),
      minimumWorkHours: (json['minimum_work_hours'] as num?)?.toInt() ?? 0,
      remainingMinutes: (json['remaining_minutes'] as num?)?.toInt() ?? 0,
      checkoutAvailableAt: json['checkout_available_at'] as String?,
      outlets: outlets is List
          ? outlets
                .whereType<Map<String, dynamic>>()
                .map(NamedRef.fromJson)
                .toList()
          : const [],
    );
  }
}
