import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/notifications/checkout_reminder_service.dart';
import '../../data/attendance_repository.dart';
import '../../data/models/attendance_status.dart';

part 'attendance_event.dart';
part 'attendance_state.dart';

class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  AttendanceBloc(this._repository, this._reminder)
      : super(const AttendanceState()) {
    on<AttendanceStatusRequested>(_onStatus);
    on<AttendanceSubmitted>(_onSubmit);
  }

  final AttendanceRepository _repository;
  final CheckoutReminderService _reminder;

  Future<void> _onStatus(
    AttendanceStatusRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(state.copyWith(status: AttendanceLoad.loading, clearError: true));
    try {
      final data = await _repository.getStatus();
      emit(state.copyWith(status: AttendanceLoad.success, data: data));
      _syncCheckoutReminder(data);
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: AttendanceLoad.failure,
        errorMessage: e.message,
      ));
    }
  }

  /// Sudah check-in (next: check-out) & ada jam tutup window → jadwalkan
  /// pengingat check-out; selain itu batalkan. Diabaikan bila gagal agar tak
  /// mengganggu alur status.
  void _syncCheckoutReminder(AttendanceStatus data) {
    final shouldRemind =
        data.nextType == 'check-out' && data.window.end != '-';
    final action = shouldRemind
        ? _reminder.scheduleBeforeWindowEnd(data.window.end)
        : _reminder.cancel();
    action.catchError((_) {});
  }

  Future<void> _onSubmit(
    AttendanceSubmitted event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(state.copyWith(submitting: true, clearError: true, clearSuccess: true));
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
