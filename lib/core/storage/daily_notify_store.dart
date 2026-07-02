import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menandai apakah suatu notifikasi (mis. "check-in sudah bisa" /
/// "check-out sudah bisa") sudah pernah ditampilkan pada hari tertentu.
/// Dipakai untuk dedup pengingat fallback (yang muncul saat app dibuka) agar
/// tidak berulang di hari yang sama. Kunci penyimpanan dibedakan per kategori.
class DailyNotifyStore {
  DailyNotifyStore(this._storage);

  final FlutterSecureStorage _storage;

  static const _aOptions = AndroidOptions(encryptedSharedPreferences: true);

  static String _stamp(DateTime day) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${day.year}-${two(day.month)}-${two(day.day)}';
  }

  /// True bila notifikasi [key] sudah pernah ditampilkan pada [day].
  Future<bool> isNotified(String key, DateTime day) async {
    final raw = await _storage.read(key: key, aOptions: _aOptions);
    return raw != null && raw == _stamp(day);
  }

  /// Tandai notifikasi [key] sudah ditampilkan pada [day].
  Future<void> markNotified(String key, DateTime day) =>
      _storage.write(key: key, value: _stamp(day), aOptions: _aOptions);
}
