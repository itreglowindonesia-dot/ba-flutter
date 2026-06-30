import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/models/named_ref.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/api_response.dart';
import 'attendance_request_api_service.dart';
import 'models/attendance_request.dart';

/// Hasil halaman riwayat pengajuan + metadata pagination.
class AttendanceRequestPageResult {
  final List<AttendanceRequest> items;
  final ApiMeta? meta;
  const AttendanceRequestPageResult(this.items, this.meta);
}

class AttendanceRequestRepository {
  AttendanceRequestRepository(this._api);

  final AttendanceRequestApiService _api;

  // Penyimpanan mock agar pengajuan baru langsung tampil di daftar saat demo.
  final List<AttendanceRequest> _mockStore = _seedMock();

  Future<AttendanceRequestPageResult> list({int page = 1}) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return AttendanceRequestPageResult(
        page == 1 ? List.unmodifiable(_mockStore) : const [],
        ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: _mockStore.length),
      );
    }
    try {
      final json = await _api.list(page: page);
      final res = ApiResponse<List<AttendanceRequest>>.listFromJson(
        json,
        (data) => data
            .whereType<Map<String, dynamic>>()
            .map(AttendanceRequest.fromJson)
            .toList(),
      );
      return AttendanceRequestPageResult(res.data ?? const [], res.meta);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<NamedRef>> outlets() async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return const [
        NamedRef(id: 1, name: 'Toko Maju Jaya'),
        NamedRef(id: 2, name: 'Indomaret Sudirman'),
        NamedRef(id: 3, name: 'Toko Berkah'),
      ];
    }
    try {
      final json = await _api.outlets();
      final res = ApiResponse<List<NamedRef>>.listFromJson(
        json,
        (data) =>
            data.whereType<Map<String, dynamic>>().map(NamedRef.fromJson).toList(),
      );
      return res.data ?? const [];
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Buat pengajuan. Mengembalikan pesan sukses.
  Future<String> create({
    required String type,
    required String reason,
    String? date,
    String? time,
    NamedRef? outlet,
    String? photoPath,
  }) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      _mockStore.insert(
        0,
        AttendanceRequest(
          id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          type: type,
          date: DateTime.tryParse(date ?? ''),
          time: time ?? '00:00:00',
          reason: reason,
          status: 'pending',
          outlet: outlet,
          createdAt: DateTime.now(),
        ),
      );
      return 'Pengajuan berhasil dikirim. Menunggu persetujuan.';
    }
    try {
      final json = await _api.create(
        type: type,
        reason: reason,
        date: date,
        time: time,
        outletId: outlet?.id,
        photoPath: photoPath,
      );
      return json['message'] as String? ?? 'Pengajuan berhasil dikirim.';
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  static List<AttendanceRequest> _seedMock() => [
        const AttendanceRequest(
          id: 5,
          type: 'day-off',
          date: null,
          time: '00:00:00',
          reason: 'Acara keluarga yang tidak bisa ditinggalkan.',
          status: 'pending',
        ).copyDate(DateTime(2026, 6, 30)),
        const AttendanceRequest(
          id: 4,
          type: 'check-in',
          time: '08:10:00',
          reason: 'Lupa absen karena ada kendala jaringan di outlet.',
          status: 'approved',
          adminNote: 'Disetujui, lain kali pastikan absen tepat waktu.',
          outlet: NamedRef(id: 1, name: 'Toko Maju Jaya'),
        ).copyDate(DateTime(2026, 6, 25)),
        const AttendanceRequest(
          id: 3,
          type: 'check-out',
          time: '17:30:00',
          reason: 'HP mati saat akan check-out sore hari.',
          status: 'rejected',
          adminNote: 'Bukti tidak memadai.',
          outlet: NamedRef(id: 2, name: 'Indomaret Sudirman'),
        ).copyDate(DateTime(2026, 6, 23)),
      ];
}

// Helper kecil untuk men-set tanggal pada konstanta seed (const tak bisa pakai
// DateTime non-const), menjaga daftar mock tetap ringkas & mudah dibaca.
extension on AttendanceRequest {
  AttendanceRequest copyDate(DateTime date) => AttendanceRequest(
        id: id,
        type: type,
        date: date,
        time: time,
        reason: reason,
        status: status,
        adminNote: adminNote,
        photoUrl: photoUrl,
        outlet: outlet,
        createdAt: date,
      );
}
