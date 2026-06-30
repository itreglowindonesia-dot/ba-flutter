import 'package:dio/dio.dart';

/// Panggilan HTTP untuk endpoint dashboard.
class DashboardApiService {
  DashboardApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getDashboard() async {
    final res = await _dio.get('/dashboard');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> meDistributor() async {
    final res = await _dio.get('/me/distributor');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> meOutlets() async {
    final res = await _dio.get('/me/outlets');
    return res.data as Map<String, dynamic>;
  }
}
