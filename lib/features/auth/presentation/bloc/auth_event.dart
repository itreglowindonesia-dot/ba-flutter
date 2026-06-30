part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// Cek sesi tersimpan saat aplikasi dibuka (splash).
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Submit kredensial login.
class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

/// Logout atas permintaan pengguna.
class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Dipicu saat token ditolak server (401) — paksa keluar sesi.
class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
