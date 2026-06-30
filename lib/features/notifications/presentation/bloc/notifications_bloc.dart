import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/app_notification.dart';
import '../../data/notifications_repository.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc(this._repository) : super(const NotificationsState()) {
    on<NotificationsRequested>(_onRequested);
    on<NotificationsMarkedAllRead>(_onMarkedAllRead);
    on<NotificationsCleared>(_onCleared);
  }

  final NotificationsRepository _repository;

  Future<void> _onRequested(
    NotificationsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.copyWith(status: NotificationsStatus.loading, clearError: true));
    try {
      final items = await _repository.list();
      emit(state.copyWith(status: NotificationsStatus.success, items: items));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: NotificationsStatus.failure,
        errorMessage: e.message,
      ));
    }
  }

  Future<void> _onMarkedAllRead(
    NotificationsMarkedAllRead event,
    Emitter<NotificationsState> emit,
  ) async {
    // Optimistik: tandai semua terbaca di UI lalu sinkron ke server.
    final now = DateTime.now();
    emit(state.copyWith(
      items: state.items
          .map((n) => n.isUnread
              ? AppNotification(
                  id: n.id,
                  type: n.type,
                  message: n.message,
                  readAt: now,
                  createdAt: n.createdAt,
                )
              : n)
          .toList(),
    ));
    try {
      await _repository.markAllRead();
    } on ApiException catch (e) {
      emit(state.copyWith(errorMessage: e.message));
    }
  }

  void _onCleared(NotificationsCleared event, Emitter<NotificationsState> emit) {
    emit(const NotificationsState());
  }
}
