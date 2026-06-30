import 'package:dio/dio.dart';

/// Panggilan HTTP untuk endpoint absensi.
class AttendanceApiService {
  AttendanceApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getStatus() async {
    final res = await _dio.get('/attendance/status');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> history({
    int page = 1,
    String? fromDate,
    String? toDate,
  }) async {
    final res = await _dio.get('/attendance', queryParameters: {
      'page': page,
      'from_date': ?fromDate,
      'to_date': ?toDate,
    });
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> detail(int id) async {
    final res = await _dio.get('/attendance/$id');
    return res.data as Map<String, dynamic>;
  }

  /// Submit check-in / check-out.
  ///
  /// [photoBase64] adalah JPEG terenkode base64; [outletId] wajib saat check-in.
  Future<Map<String, dynamic>> submit({
    required String type,
    int? outletId,
    required String latitude,
    required String longitude,
    required String photoBase64,
  }) async {
    // Kontrak: latitude/longitude numerik; photo sebagai data URI base64 JPEG.
    final photo = photoBase64.startsWith('data:')
        ? photoBase64
        : 'data:image/jpeg;base64,$photoBase64';
    final res = await _dio.post('/attendance', data: {
      'type': type,
      'outlet_id': ?outletId,
      'latitude': double.tryParse(latitude) ?? latitude,
      'longitude': double.tryParse(longitude) ?? longitude,
      'photo': photo,
    });
    return res.data as Map<String, dynamic>;
  }
}
