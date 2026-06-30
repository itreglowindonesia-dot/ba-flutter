import 'package:dio/dio.dart';

/// Panggilan HTTP mentah untuk endpoint autentikasi.
///
/// Hanya bertugas memanggil Dio & mengembalikan body JSON; transformasi ke
/// model dilakukan oleh repository.
class AuthApiService {
  AuthApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
      'device_name': 'flutter-app',
    });
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> me() async {
    final res = await _dio.get('/auth/me');
    return res.data as Map<String, dynamic>;
  }

  /// Outlet/toko yang di-assign ke BA.
  Future<Map<String, dynamic>> meOutlets() async {
    final res = await _dio.get('/me/outlets');
    return res.data as Map<String, dynamic>;
  }

  /// Detail profil lengkap (termasuk `rbs_name`, `kam_name`, EmployeeProfile).
  Future<Map<String, dynamic>> getProfile() async {
    final res = await _dio.get('/profile');
    return res.data as Map<String, dynamic>;
  }

  Future<void> logout() async {
    await _dio.post('/auth/logout');
  }
}
