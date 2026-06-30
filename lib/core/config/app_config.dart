/// Konfigurasi terpusat aplikasi.
///
/// Ganti [appUrl] dengan URL backend Anda. `baseUrl` otomatis menambahkan
/// prefix `/api/v1` sesuai kontrak API.
class AppConfig {
  AppConfig._();

  /// Root URL backend (tanpa trailing slash).
  ///
  /// Default mengarah ke server dev resmi (HTTPS). Untuk backend lokal dari
  /// emulator Android, override: `--dart-define=APP_URL=http://10.0.2.2:8000`.
  static const String appUrl = String.fromEnvironment(
    'APP_URL',
    defaultValue: 'https://dev.sinergigroup.co.id',
  );

  /// Base URL REST API (`{APP_URL}/api/v1`).
  static String get baseUrl => '$appUrl/api/v1';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// Zona waktu kontrak API.
  static const String timezone = 'Asia/Jakarta';

  /// Mode mock/dummy: login & sesi diproses lokal tanpa backend.
  ///
  /// Aktifkan untuk demo/pengembangan UI. Set `false` (atau jalankan dengan
  /// `--dart-define=USE_MOCK_AUTH=false`) untuk memakai API sungguhan.
  static const bool useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: false,
  );

  /// Kredensial dummy yang diterima saat [useMockAuth] aktif.
  static const String mockEmail = 'ba@demo.com';
  static const String mockPassword = 'password';
}
