import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';

/// Membangun & mengonfigurasi instance [Dio] terpusat.
///
/// Interceptor:
///  - inject header `Authorization: Bearer {token}` & `Accept: application/json`
///  - panggil [onUnauthorized] saat menerima 401 (dipakai untuk paksa logout)
class DioClient {
  DioClient(this._tokenStorage, {this.onUnauthorized}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: {'Accept': 'application/json'},
        // Biarkan semua status lewat ke interceptor agar penanganan error
        // terpusat di ApiException.
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final status = response.statusCode ?? 0;
          if (status == 401) {
            onUnauthorized?.call();
            handler.reject(
              DioException(
                requestOptions: response.requestOptions,
                response: response,
                type: DioExceptionType.badResponse,
              ),
            );
            return;
          }
          // Perlakukan status >= 400 sebagai error agar ditangani repository.
          if (status >= 400) {
            handler.reject(
              DioException(
                requestOptions: response.requestOptions,
                response: response,
                type: DioExceptionType.badResponse,
              ),
            );
            return;
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final TokenStorage _tokenStorage;

  /// Dipanggil sekali setiap kali server membalas 401.
  ///
  /// Non-final agar bisa di-set setelah konstruksi (menghindari ketergantungan
  /// melingkar dengan AuthBloc).
  void Function()? onUnauthorized;

  late final Dio _dio;

  Dio get dio => _dio;
}
