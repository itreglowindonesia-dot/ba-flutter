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

  /// Tanggal (yyyy-MM-dd) terakhir notifikasi "check-out sudah bisa" ditampilkan,
  /// agar pengingat fallback saat app dibuka tidak muncul berulang di hari sama.
  static const String checkoutNotifiedDateKey = 'attendance_checkout_notified_date';

  /// Tanggal (yyyy-MM-dd) terakhir notifikasi "waktunya check-in" ditampilkan,
  /// untuk dedup pengingat fallback check-in di hari yang sama.
  static const String checkInNotifiedDateKey = 'attendance_checkin_notified_date';

  // Pagination default.
  static const int defaultPerPage = 15;
}
