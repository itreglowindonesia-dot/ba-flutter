import 'package:dio/dio.dart';

/// Exception ter-normalisasi untuk seluruh kegagalan jaringan/API.
///
/// `errors` memetakan nama field → daftar pesan validasi (status 422),
/// dipakai form untuk menampilkan error per-field.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, List<String>>? errors;

  const ApiException(
    this.message, {
    this.statusCode,
    this.errors,
  });

  /// True bila sesi tidak valid (token kedaluwarsa / belum login).
  bool get isUnauthorized => statusCode == 401;

  /// Ambil pesan validasi pertama untuk sebuah field.
  String? fieldError(String field) {
    final list = errors?[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  /// Ubah [DioException] menjadi [ApiException] yang ramah pengguna.
  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          'Koneksi timeout. Periksa jaringan Anda lalu coba lagi.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        );
      case DioExceptionType.cancel:
        return const ApiException('Permintaan dibatalkan.');
      case DioExceptionType.badCertificate:
        return const ApiException('Sertifikat server tidak valid.');
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        return ApiException._fromResponse(e);
    }
  }

  factory ApiException._fromResponse(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;

    String message = 'Terjadi kesalahan. Silakan coba lagi.';
    Map<String, List<String>>? errors;

    if (data is Map<String, dynamic>) {
      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        message = data['message'] as String;
      }
      final rawErrors = data['errors'];
      if (rawErrors is Map<String, dynamic>) {
        errors = rawErrors.map(
          (key, value) => MapEntry(
            key,
            (value is List)
                ? value.map((e) => '$e').toList()
                : <String>['$value'],
          ),
        );
      }
    }

    // Pesan default berdasar kode status bila server tidak menyertakan message.
    if (data is! Map || (data['message'] is! String)) {
      switch (status) {
        case 401:
          message = 'Sesi berakhir. Silakan login kembali.';
          break;
        case 403:
          message = 'Anda tidak memiliki akses ke sumber daya ini.';
          break;
        case 404:
          message = 'Data tidak ditemukan.';
          break;
        case 422:
          message = 'Data yang dikirim tidak valid.';
          break;
        default:
          if (status != null && status >= 500) {
            message = 'Server sedang bermasalah. Coba beberapa saat lagi.';
          }
      }
    }

    return ApiException(message, statusCode: status, errors: errors);
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
