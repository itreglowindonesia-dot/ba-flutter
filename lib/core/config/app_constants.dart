/// Konstanta global non-konfigurasi (key storage, locale, dll).
class AppConstants {
  AppConstants._();

  static const String localeId = 'id_ID';

  // Secure storage keys.
  static const String tokenKey = 'auth_token';
  static const String userKey = 'auth_user';

  /// Waktu check-in terakhir (ISO-8601) untuk hitung-mundur sisa jam kerja
  /// secara lokal, tidak bergantung snapshot server.
  static const String checkInAtKey = 'attendance_checkin_at';

  // Pagination default.
  static const int defaultPerPage = 15;
}
