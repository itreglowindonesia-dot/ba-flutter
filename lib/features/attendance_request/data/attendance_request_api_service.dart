import 'package:dio/dio.dart';

/// Panggilan HTTP untuk endpoint pengajuan absensi.
class AttendanceRequestApiService {
  AttendanceRequestApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> list({int page = 1}) async {
    final res = await _dio.get('/attendance-requests', queryParameters: {
      'page': page,
    });
    return res.data as Map<String, dynamic>;
  }

  /// Outlet milik BA (untuk pengajuan check-in/check-out).
  Future<Map<String, dynamic>> outlets() async =>
      (await _dio.get('/me/outlets')).data as Map<String, dynamic>;

  /// Buat pengajuan baru (multipart/form-data).
  ///
  /// [photoPath] wajib untuk `check-in`/`check-out`, abaikan untuk `day-off`.
  Future<Map<String, dynamic>> create({
    required String type,
    required String reason,
    String? date,
    String? time,
    int? outletId,
    String? photoPath,
  }) async {
    final form = FormData.fromMap({
      'type': type,
      'reason': reason,
      'date': ?date,
      'time': ?time,
      'outlet_id': ?outletId,
      if (photoPath != null)
        'photo': await MultipartFile.fromFile(photoPath, filename: 'photo.jpg'),
    });
    final res = await _dio.post('/attendance-requests', data: form);
    return res.data as Map<String, dynamic>;
  }
}
