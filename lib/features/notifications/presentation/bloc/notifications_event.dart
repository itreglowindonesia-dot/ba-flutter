part of 'notifications_bloc.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => const [];
}

/// Muat / refresh daftar notifikasi.
class NotificationsRequested extends NotificationsEvent {
  const NotificationsRequested();
}

/// Tandai semua notifikasi sudah dibaca.
class NotificationsMarkedAllRead extends NotificationsEvent {
  const NotificationsMarkedAllRead();
}

/// Bersihkan state (mis. saat logout).
class NotificationsCleared extends NotificationsEvent {
  const NotificationsCleared();
}
