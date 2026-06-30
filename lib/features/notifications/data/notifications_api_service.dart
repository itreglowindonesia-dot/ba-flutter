import 'package:dio/dio.dart';

/// Panggilan HTTP untuk endpoint notifikasi.
class NotificationsApiService {
  NotificationsApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> list() async {
    final res = await _dio.get('/notifications');
    return res.data as Map<String, dynamic>;
  }

  Future<void> markAllRead() async {
    await _dio.post('/notifications/mark-as-read');
  }
}
