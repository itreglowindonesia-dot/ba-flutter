import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/attendance_request_repository.dart';

part 'attendance_request_form_event.dart';
part 'attendance_request_form_state.dart';

class AttendanceRequestFormBloc
    extends Bloc<AttendanceRequestFormEvent, AttendanceRequestFormState> {
  AttendanceRequestFormBloc(this._repository)
      : super(const AttendanceRequestFormState()) {
    on<AttendanceRequestFormStarted>(_onStarted);
    on<AttendanceRequestFormSubmitted>(_onSubmitted);
  }

  final AttendanceRequestRepository _repository;

  Future<void> _onStarted(
    AttendanceRequestFormStarted event,
    Emitter<AttendanceRequestFormState> emit,
  ) async {
    emit(state.copyWith(refStatus: RefStatus.loading));
    try {
      final outlets = await _repository.outlets();
      emit(state.copyWith(refStatus: RefStatus.ready, outlets: outlets));
    } on ApiException catch (e) {
      emit(state.copyWith(refStatus: RefStatus.failure, errorMessage: e.message));
    }
  }

  Future<void> _onSubmitted(
    AttendanceRequestFormSubmitted event,
    Emitter<AttendanceRequestFormState> emit,
  ) async {
    emit(state.copyWith(submitting: true, clearMessages: true));
    try {
      final message = await _repository.create(
        type: event.type,
        reason: event.reason,
        date: event.date,
        time: event.time,
        outlet: event.outlet,
        photoPath: event.photoPath,
      );
      emit(state.copyWith(submitting: false, successMessage: message));
    } on ApiException catch (e) {
      emit(state.copyWith(submitting: false, errorMessage: e.message));
    }
  }
}
