import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/attendance_reminder_scheduler.dart';
import '../../data/attendance_repository.dart';
import '../../data/models/attendance_status.dart';

part 'attendance_event.dart';
part 'attendance_state.dart';

class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  AttendanceBloc(this._repository, this._scheduler)
    : super(const AttendanceState()) {
    on<AttendanceStatusRequested>(_onStatus);
    on<AttendanceSubmitted>(_onSubmit);
  }

  final AttendanceRepository _repository;
  final AttendanceReminderScheduler _scheduler;

  Future<void> _onStatus(
    AttendanceStatusRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(state.copyWith(status: AttendanceLoad.loading, clearError: true));
    try {
      final data = await _repository.getStatus();
      emit(state.copyWith(status: AttendanceLoad.success, data: data));
      // Jangan blokir alur status; kegagalan penjadwalan diabaikan (di-log).
      _scheduler.sync(data).catchError((Object e, StackTrace s) {
        debugPrint('[Notif] scheduler.sync error: $e\n$s');
      });
    } on ApiException catch (e) {
      emit(
        state.copyWith(status: AttendanceLoad.failure, errorMessage: e.message),
      );
    }
  }

  Future<void> _onSubmit(
    AttendanceSubmitted event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(
      state.copyWith(submitting: true, clearError: true, clearSuccess: true),
    );
    try {
      final message = await _repository.submit(
        type: event.type,
        outletId: event.outletId,
        latitude: event.latitude,
        longitude: event.longitude,
        photoBase64: event.photoBase64,
      );
      emit(state.copyWith(submitting: false, successMessage: message));
      // Muat ulang status agar tombol berganti (check-in → check-out).
      add(const AttendanceStatusRequested());
    } on ApiException catch (e) {
      emit(state.copyWith(submitting: false, errorMessage: e.message));
    }
  }
}
