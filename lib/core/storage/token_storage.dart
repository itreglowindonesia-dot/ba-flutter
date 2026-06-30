import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_constants.dart';

/// Penyimpanan aman untuk token autentikasi & cache JSON user.
class TokenStorage {
  TokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const _aOptions = AndroidOptions(encryptedSharedPreferences: true);

  Future<void> saveToken(String token) =>
      _storage.write(key: AppConstants.tokenKey, value: token, aOptions: _aOptions);

  Future<String?> readToken() =>
      _storage.read(key: AppConstants.tokenKey, aOptions: _aOptions);

  Future<bool> hasToken() async => (await readToken())?.isNotEmpty ?? false;

  Future<void> saveUser(String userJson) =>
      _storage.write(key: AppConstants.userKey, value: userJson, aOptions: _aOptions);

  Future<String?> readUser() =>
      _storage.read(key: AppConstants.userKey, aOptions: _aOptions);

  Future<void> clear() async {
    await _storage.delete(key: AppConstants.tokenKey, aOptions: _aOptions);
    await _storage.delete(key: AppConstants.userKey, aOptions: _aOptions);
  }
}
