import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/auth_repository.dart';
import '../../data/models/user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Bloc sesi aplikasi: pengecekan awal, login, logout, & expiry.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthState()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginRequested>(_onLogin);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final AuthRepository _repository;

  Future<void> _onCheck(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Durasi minimum agar splash/flash screen sempat tampil.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!await _repository.hasToken()) {
      emit(state.copyWith(status: AuthStatus.unauthenticated, clearUser: true));
      return;
    }

    // Tampilkan user cache lebih dulu (jika ada) untuk pengalaman instan.
    final cached = await _repository.cachedUser();
    try {
      final user = await _repository.fetchMe();
      emit(state.copyWith(status: AuthStatus.authenticated, user: user));
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _repository.clearSession();
        emit(
          state.copyWith(status: AuthStatus.unauthenticated, clearUser: true),
        );
      } else if (cached != null) {
        // Jaringan bermasalah tapi token masih ada → izinkan masuk offline.
        emit(state.copyWith(status: AuthStatus.authenticated, user: cached));
      } else {
        emit(
          state.copyWith(status: AuthStatus.unauthenticated, clearUser: true),
        );
      }
    }
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(submitting: true, clearError: true));
    try {
      final result = await _repository.login(
        email: event.email,
        password: event.password,
      );
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: result.user,
          submitting: false,
          clearError: true,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          submitting: false,
          errorMessage: e.message,
          fieldErrors: e.errors,
        ),
      );
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.logout();
    emit(state.copyWith(status: AuthStatus.unauthenticated, clearUser: true));
  }

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.clearSession();
    emit(state.copyWith(status: AuthStatus.unauthenticated, clearUser: true));
  }
}
