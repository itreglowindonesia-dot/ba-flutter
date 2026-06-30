import '../config/app_config.dart';

/// Normalkan URL media dari server agar bisa dimuat `Image.network`.
///
/// - URL relatif (mis. `/storage/...`) dilengkapi host `AppConfig.appUrl`.
/// - URL absolut berhost lokal backend (`localhost`/`127.0.0.1`/`10.0.2.2`)
///   ditulis ulang ke origin `AppConfig.appUrl`. Backend kerap mengembalikan
///   `http://localhost:8000/...` (dari config `APP_URL`-nya), sedangkan dari
///   device/emulator `localhost` menunjuk device itu sendiri. Host produksi
///   (mis. `https://dev.sinergigroup.co.id`) tidak diubah.
String? absoluteMediaUrl(String? raw) {
  final url = raw?.trim();
  if (url == null || url.isEmpty) return null;

  final base = AppConfig.appUrl;
  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    return url.startsWith('/') ? '$base$url' : '$base/$url';
  }

  final parsed = Uri.tryParse(url);
  const localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};
  if (parsed != null && localHosts.contains(parsed.host)) {
    final baseUri = Uri.parse(base);
    return parsed
        .replace(scheme: baseUri.scheme, host: baseUri.host, port: baseUri.port)
        .toString();
  }
  return url;
}
