import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/models/named_ref.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/api_response.dart';
import '../../../core/storage/check_in_store.dart';
import 'attendance_api_service.dart';
import 'models/attendance.dart';
import 'models/attendance_status.dart';

/// Hasil halaman riwayat absensi + metadata pagination.
class AttendanceHistoryPage {
  final List<Attendance> items;
  final ApiMeta? meta;
  const AttendanceHistoryPage(this.items, this.meta);
}

class AttendanceRepository {
  AttendanceRepository(this._api, this._checkIn);

  final AttendanceApiService _api;
  final CheckInStore _checkIn;

  // State mock sederhana agar tombol berganti check-in → check-out di demo.
  bool _mockCheckedIn = false;

  // Waktu check-in terakhir (mock) untuk menegakkan aturan minimum jam kerja.
  DateTime? _mockCheckInAt;

  // Minimum durasi kerja sebelum boleh check-out (kontrak: 8 jam).
  static const Duration _minWorkDuration = Duration(hours: 8);

  Future<AttendanceStatus> getStatus() async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return _mockStatus();
    }
    try {
      final json = await _api.getStatus();
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw const ApiException('Gagal memuat status absensi.');
      }
      final resolved = await _applyLocalCheckIn(
        AttendanceStatus.fromJson(data),
      );
      if (kDebugMode) {
        debugPrint('STATUS server RAW: ${json['data']}');
        debugPrint(
          'STATUS resolved: checkInAt=${resolved.checkInAt} '
          'remaining=${resolved.remainingMinutes}m '
          'checkout_at=${resolved.checkoutAvailableAt} '
          'window=${resolved.window.start}-${resolved.window.end} '
          'canSubmit=${resolved.canSubmit} | now=${DateTime.now()}',
        );
      }
      return resolved;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Hitung sisa jam kerja dari jam check-in **sebenarnya**, karena server
  /// kerap mengirim `remaining_minutes`/`checkout_available_at` null.
  ///
  /// Jangkar = **jam check-in resmi hari ini dari server (riwayat)** — sumber
  /// kebenaran, konsisten dengan tab Riwayat. Catatan lokal (`CheckInStore`)
  /// hanya cadangan sesaat setelah check-in sebelum riwayat ter-update; tidak
  /// dipakai sebagai jangkar utama agar tidak meleset dari data server
  /// (mis. jam tap lokal ≠ jam tercatat server).
  Future<AttendanceStatus> _applyLocalCheckIn(AttendanceStatus status) async {
    if (status.isCheckIn) {
      await _checkIn.clear();
      return status;
    }

    final now = DateTime.now();
    bool sameDay(DateTime d) =>
        d.year == now.year && d.month == now.month && d.day == now.day;

    // 1. Jam + outlet check-in resmi dari riwayat (otoritatif).
    final found = await _fetchTodayCheckIn(now);
    DateTime? at = found?.at;
    final NamedRef? checkInOutlet = found?.outlet;
    // 2. Cadangan: catatan lokal (hanya bila riwayat belum memuat check-in).
    if (at == null) {
      final local = await _checkIn.read();
      if (local != null && sameDay(local)) at = local;
    }
    if (at == null) return status;

    final target = at.add(Duration(hours: status.minimumWorkHours));
    final remaining = target.difference(now);
    final mins = remaining.inMinutes > 0 ? remaining.inMinutes : 0;
    final hh = target.hour.toString().padLeft(2, '0');
    final mm = target.minute.toString().padLeft(2, '0');

    return status.copyWith(
      checkInAt: at,
      checkInOutlet: checkInOutlet,
      remainingMinutes: mins,
      checkoutAvailableAt: '$hh:$mm',
      // Selama belum 8 jam, tegakkan blokir lokal agar UI konsisten.
      canSubmit: mins > 0 ? false : null,
      blockReason: mins > 0
          ? 'Belum mencapai minimal ${status.minimumWorkHours} jam kerja.'
          : null,
    );
  }

  /// Ambil jam + outlet check-in hari ini dari riwayat (`GET /attendance`).
  /// Mengembalikan `at` (DateTime lokal hari ini pada jam check-in) dan `outlet`
  /// (bila ada di record), atau null bila tidak ada check-in hari ini.
  Future<({DateTime at, NamedRef? outlet})?> _fetchTodayCheckIn(
    DateTime now,
  ) async {
    String two(int v) => v.toString().padLeft(2, '0');
    final today = '${now.year}-${two(now.month)}-${two(now.day)}';
    try {
      final json = await _api.history(page: 1, fromDate: today, toDate: today);
      final list = json['data'] as List?;
      if (list == null) return null;
      for (final item in list) {
        if (item is Map<String, dynamic> && item['type'] == 'check-in') {
          final parts = (item['time'] as String? ?? '').split(':');
          if (parts.isEmpty) continue;
          final h = int.tryParse(parts[0]);
          final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
          final s = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
          if (h != null) {
            return (
              at: DateTime(now.year, now.month, now.day, h, m, s),
              outlet: NamedRef.fromJsonOrNull(item['outlet']),
            );
          }
        }
      }
    } catch (_) {
      // Diamkan: fallback gagal → biarkan tanpa countdown.
    }
    return null;
  }

  /// Submit check-in / check-out. Mengembalikan pesan sukses.
  Future<String> submit({
    required String type,
    int? outletId,
    required String latitude,
    required String longitude,
    required String photoBase64,
  }) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (type == 'check-in') {
        _mockCheckedIn = true;
        _mockCheckInAt = DateTime.now();
      } else {
        _mockCheckedIn = false;
        _mockCheckInAt = null;
      }
      return type == 'check-in'
          ? 'Check-in berhasil dicatat.'
          : 'Check-out berhasil dicatat.';
    }
    try {
      final json = await _api.submit(
        type: type,
        outletId: outletId,
        latitude: latitude,
        longitude: longitude,
        photoBase64: photoBase64,
      );
      // Rekam waktu check-in lokal (untuk hitung-mundur sisa jam kerja);
      // bersihkan saat check-out.
      if (type == 'check-in') {
        await _checkIn.save(DateTime.now());
      } else {
        await _checkIn.clear();
      }
      return json['message'] as String? ?? 'Absensi berhasil dicatat.';
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'SUBMIT $type GAGAL: status=${e.response?.statusCode} '
          'body=${e.response?.data}',
        );
      }
      throw ApiException.fromDio(e);
    }
  }

  // ===================== RIWAYAT =====================
  Future<AttendanceHistoryPage> history({
    int page = 1,
    String? fromDate,
    String? toDate,
  }) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return AttendanceHistoryPage(
        page == 1 ? _mockHistory() : const [],
        const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 6),
      );
    }
    try {
      final json = await _api.history(
        page: page,
        fromDate: fromDate,
        toDate: toDate,
      );
      final res = ApiResponse<List<Attendance>>.listFromJson(
        json,
        (data) => data
            .whereType<Map<String, dynamic>>()
            .map(Attendance.fromJson)
            .toList(),
      );
      return AttendanceHistoryPage(res.data ?? const [], res.meta);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Attendance> detail(int id) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      return _mockHistory().firstWhere(
        (a) => a.id == id,
        orElse: () => _mockHistory().first,
      );
    }
    try {
      final json = await _api.detail(id);
      if (kDebugMode) debugPrint('GET /attendance/$id -> $json');
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw const ApiException('Detail absensi tidak ditemukan.');
      }
      return Attendance.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  List<Attendance> _mockHistory() {
    Attendance rec(
      int id,
      int dayOffset,
      String type,
      String time,
      String status, {
      int late = 0,
    }) {
      return Attendance(
        id: id,
        type: type,
        date: DateTime(2026, 6, 29 - dayOffset),
        time: time,
        status: status,
        lateMinutes: late,
        latitude: '-6.200000',
        longitude: '106.816666',
        outlet: const NamedRef(id: 1, name: 'Toko Maju Jaya'),
        createdAt: DateTime(2026, 6, 29 - dayOffset),
      );
    }

    return [
      rec(106, 0, 'check-in', '08:02:00', 'present'),
      rec(105, 1, 'check-out', '17:05:00', 'present'),
      rec(104, 1, 'check-in', '08:15:00', 'late', late: 15),
      rec(103, 2, 'check-out', '17:00:00', 'present'),
      rec(102, 2, 'check-in', '07:58:00', 'present'),
      rec(101, 3, 'check-out', '16:50:00', 'present'),
    ];
  }

  AttendanceStatus _mockStatus() {
    // Saat sudah check-in, check-out hanya boleh setelah minimum jam kerja
    // terpenuhi (kontrak: 8 jam). Selain itu, absensi selalu boleh.
    var canSubmit = true;
    String? blockReason;
    var remainingMinutes = 0;
    String? checkoutAvailableAt;
    if (_mockCheckedIn && _mockCheckInAt != null) {
      final availableAt = _mockCheckInAt!.add(_minWorkDuration);
      checkoutAvailableAt =
          '${availableAt.hour.toString().padLeft(2, '0')}:${availableAt.minute.toString().padLeft(2, '0')}';
      final remaining =
          _minWorkDuration - DateTime.now().difference(_mockCheckInAt!);
      if (remaining > Duration.zero) {
        canSubmit = false;
        remainingMinutes = remaining.inMinutes;
        final h = remaining.inHours;
        final m = remaining.inMinutes % 60;
        blockReason =
            'Belum mencapai minimal ${_minWorkDuration.inHours} jam kerja. Sisa waktu: $h jam $m menit.';
      }
    }

    return AttendanceStatus(
      isWorkingDay: true,
      isDayOff: false,
      nextType: _mockCheckedIn ? 'check-out' : 'check-in',
      canSubmit: canSubmit,
      blockReason: blockReason,
      window: const AttendanceWindow(start: '07:00', end: '17:00'),
      minimumWorkHours: _minWorkDuration.inHours,
      remainingMinutes: remainingMinutes,
      checkoutAvailableAt: checkoutAvailableAt,
      checkInOutlet: _mockCheckedIn
          ? const NamedRef(id: 1, name: 'Toko Maju Jaya')
          : null,
      outlets: const [
        NamedRef(id: 1, name: 'Toko Maju Jaya'),
        NamedRef(id: 2, name: 'Indomaret Sudirman'),
        NamedRef(id: 3, name: 'Toko Berkah'),
      ],
    );
  }
}
