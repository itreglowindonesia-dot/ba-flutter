import 'package:dio/dio.dart';

/// Panggilan HTTP untuk endpoint laporan & data referensi terkait.
class ReportsApiService {
  ReportsApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> list({
    int page = 1,
    String? fromDate,
    String? toDate,
    int? outletId,
  }) async {
    final res = await _dio.get('/reports', queryParameters: {
      'page': page,
      // Kontrak memakai start_date/end_date (berbeda dgn endpoint absensi).
      'start_date': ?fromDate,
      'end_date': ?toDate,
      'outlet_id': ?outletId,
    });
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> detail(String groupId) async {
    final res = await _dio.get('/reports/$groupId');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final res = await _dio.post('/reports', data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> update(
      String groupId, Map<String, dynamic> body) async {
    final res = await _dio.put('/reports/$groupId', data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<void> delete(String groupId) async {
    await _dio.delete('/reports/$groupId');
  }

  // --- Data referensi ---
  Future<Map<String, dynamic>> distributor() async =>
      (await _dio.get('/me/distributor')).data as Map<String, dynamic>;

  Future<Map<String, dynamic>> outlets() async =>
      (await _dio.get('/me/outlets')).data as Map<String, dynamic>;

  Future<Map<String, dynamic>> provinces() async =>
      (await _dio.get('/provinces')).data as Map<String, dynamic>;

  Future<Map<String, dynamic>> cities(int provinceId) async =>
      (await _dio.get('/provinces/$provinceId/cities')).data
          as Map<String, dynamic>;

  Future<Map<String, dynamic>> brands() async =>
      (await _dio.get('/brands')).data as Map<String, dynamic>;

  Future<Map<String, dynamic>> products(int brandId) async =>
      (await _dio.get('/brands/$brandId/products')).data
          as Map<String, dynamic>;
}
