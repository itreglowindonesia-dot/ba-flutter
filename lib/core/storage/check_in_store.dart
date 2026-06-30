import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_constants.dart';

/// Menyimpan waktu check-in terakhir secara lokal agar hitung-mundur sisa jam
/// kerja dapat dihitung dari jam check-in sebenarnya (presisi detik), tanpa
/// bergantung pada snapshot `remaining_minutes` dari server.
class CheckInStore {
  CheckInStore(this._storage);

  final FlutterSecureStorage _storage;

  static const _aOptions = AndroidOptions(encryptedSharedPreferences: true);

  Future<void> save(DateTime at) => _storage.write(
        key: AppConstants.checkInAtKey,
        value: at.toIso8601String(),
        aOptions: _aOptions,
      );

  Future<DateTime?> read() async {
    final raw =
        await _storage.read(key: AppConstants.checkInAtKey, aOptions: _aOptions);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> clear() =>
      _storage.delete(key: AppConstants.checkInAtKey, aOptions: _aOptions);
}
