part of 'auth_bloc.dart';

enum AuthStatus {
  /// Belum diketahui (saat splash / pengecekan awal).
  unknown,
  authenticated,
  unauthenticated,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final User? user;

  /// Sedang memproses login.
  final bool submitting;

  /// Pesan error login untuk ditampilkan (snackbar).
  final String? errorMessage;

  /// Error validasi per-field dari server (422).
  final Map<String, List<String>>? fieldErrors;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.submitting = false,
    this.errorMessage,
    this.fieldErrors,
  });

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool? submitting,
    String? errorMessage,
    Map<String, List<String>>? fieldErrors,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      submitting: submitting ?? this.submitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors: clearError ? null : (fieldErrors ?? this.fieldErrors),
    );
  }

  @override
  List<Object?> get props =>
      [status, user, submitting, errorMessage, fieldErrors];
}
