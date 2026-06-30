import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/models/named_ref.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import 'auth_api_service.dart';
import 'models/user.dart';

/// Token & user palsu untuk mode [AppConfig.useMockAuth].
const _mockToken = 'mock-token';

const _mockUser = User(
  id: 1,
  name: 'Budi Santoso',
  email: AppConfig.mockEmail,
  role: 'ba',
  rbsName: 'Andi Wijaya',
  kamName: 'Rina Pratiwi',
  distributor: DistributorRef(id: 3, name: 'PT Distributor Sejahtera'),
  profile: UserProfile(
    nik: '3201234567890001',
    gender: 'Laki-laki',
    dob: '1995-04-12',
    address: 'Jl. Merdeka No. 10, Jakarta',
    phone: '081234567890',
    employmentStatus: 'Tetap',
    joinDate: '2023-01-15',
  ),
);

/// Hasil login: token + user.
class AuthResult {
  final String token;
  final User user;
  const AuthResult({required this.token, required this.user});
}

/// Orkestrasi autentikasi: panggil API, kelola token & cache user.
class AuthRepository {
  AuthRepository(this._api, this._storage);

  final AuthApiService _api;
  final TokenStorage _storage;

  /// Login, simpan token + user aman, lalu kembalikan hasilnya.
  ///
  /// Hanya role `ba` & akun aktif yang diizinkan (validasi tambahan klien;
  /// server tetap sumber kebenaran).
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    if (AppConfig.useMockAuth) {
      return _mockLogin(email: email, password: password);
    }
    try {
      final json = await _api.login(email: email, password: password);
      final data = json['data'] as Map<String, dynamic>?;
      final token = data?['token'] as String?;
      final userJson = data?['user'] as Map<String, dynamic>?;

      if (token == null || userJson == null) {
        throw const ApiException('Respons login tidak valid dari server.');
      }

      final user = User.fromJson(userJson);
      if (user.role != 'ba') {
        throw const ApiException(
          'Akun ini tidak memiliki akses ke aplikasi BA.',
        );
      }

      await _storage.saveToken(token);
      await _storage.saveUser(user.encode());
      return AuthResult(token: token, user: user);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Login dummy lokal: validasi kredensial demo & simpan sesi palsu.
  Future<AuthResult> _mockLogin({
    required String email,
    required String password,
  }) async {
    // Simulasikan latensi jaringan agar loading state terlihat.
    await Future<void>.delayed(const Duration(milliseconds: 600));

    final emailOk =
        email.trim().toLowerCase() == AppConfig.mockEmail.toLowerCase();
    final passwordOk = password == AppConfig.mockPassword;
    if (!emailOk || !passwordOk) {
      throw const ApiException(
        'Email atau password salah.',
        statusCode: 401,
      );
    }

    await _storage.saveToken(_mockToken);
    await _storage.saveUser(_mockUser.encode());
    return const AuthResult(token: _mockToken, user: _mockUser);
  }

  /// Ambil user dari server (validasi token saat splash).
  Future<User> fetchMe() async {
    if (AppConfig.useMockAuth) {
      return (await cachedUser()) ?? _mockUser;
    }
    try {
      final json = await _api.me();
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw const ApiException('Gagal memuat data pengguna.');
      }
      final user = User.fromJson(data);
      await _storage.saveUser(user.encode());
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// Detail profil lengkap dari `GET /profile` (termasuk `rbs_name`,
  /// `kam_name`, EmployeeProfile) — dipakai halaman Profil. Hasilnya juga
  /// di-cache agar tampilan lain (mis. dashboard) ikut terisi.
  Future<User> fetchProfile() async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return (await cachedUser()) ?? _mockUser;
    }
    try {
      final json = await _api.getProfile();
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw const ApiException('Gagal memuat profil.');
      }
      final user = User.fromJson(data);
      await _storage.saveUser(user.encode());
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// User yang di-cache (untuk tampilan instan tanpa menunggu jaringan).
  Future<User?> cachedUser() async {
    final raw = await _storage.readUser();
    if (raw == null || raw.isEmpty) return null;
    try {
      return User.decode(raw);
    } catch (_) {
      return null;
    }
  }

  /// Outlet/toko yang di-assign ke BA (untuk halaman Profil).
  Future<List<NamedRef>> myOutlets() async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return const [
        NamedRef(id: 1, name: 'Guardian TSM'),
        NamedRef(id: 2, name: 'Watson Senayan City'),
        NamedRef(id: 3, name: 'Toko Maju Jaya'),
      ];
    }
    try {
      final json = await _api.meOutlets();
      final data = json['data'];
      return data is List
          ? data
              .whereType<Map<String, dynamic>>()
              .map(NamedRef.fromJson)
              .toList()
          : const [];
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<bool> hasToken() => _storage.hasToken();

  /// Logout: revoke di server (best-effort) lalu bersihkan storage lokal.
  Future<void> logout() async {
    if (AppConfig.useMockAuth) {
      await _storage.clear();
      return;
    }
    try {
      await _api.logout();
    } catch (_) {
      // Abaikan kegagalan jaringan; tetap bersihkan sesi lokal.
    }
    await _storage.clear();
  }

  /// Bersihkan sesi lokal tanpa memanggil server (mis. dipaksa oleh 401).
  Future<void> clearSession() => _storage.clear();
}
