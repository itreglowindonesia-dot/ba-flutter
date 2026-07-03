import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/attendance_request_repository.dart';
import '../../data/models/attendance_request.dart';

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

      // Muat pengajuan yang sudah ada untuk guard anti-duplikat. Kegagalan di
      // sini tidak menggagalkan form — guard hanya tidak aktif.
      List<AttendanceRequest> existing = const [];
      try {
        existing = (await _repository.list()).items;
      } catch (_) {
        // abaikan; form tetap bisa dipakai tanpa data guard.
      }

      emit(state.copyWith(
        refStatus: RefStatus.ready,
        outlets: outlets,
        existingRequests: existing,
      ));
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
      // Utamakan pesan validasi detail (mis. anti-duplikat dari `errors.date`)
      // daripada pesan generik "Validasi gagal.".
      emit(state.copyWith(submitting: false, errorMessage: _detailMessage(e)));
    }
  }

  /// Ambil pesan validasi field pertama bila ada; jika tidak, pakai message.
  String _detailMessage(ApiException e) {
    final errors = e.errors;
    if (errors != null && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first.isNotEmpty) return first.first;
    }
    return e.message;
  }
}
