import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/report_detail.dart';
import '../../data/reports_repository.dart';

part 'report_detail_event.dart';
part 'report_detail_state.dart';

class ReportDetailBloc extends Bloc<ReportDetailEvent, ReportDetailState> {
  ReportDetailBloc(this._repository) : super(const ReportDetailState()) {
    on<ReportDetailRequested>(_onRequested);
    on<ReportDetailDeleted>(_onDeleted);
  }

  final ReportsRepository _repository;

  Future<void> _onRequested(
    ReportDetailRequested event,
    Emitter<ReportDetailState> emit,
  ) async {
    emit(state.copyWith(status: ReportDetailStatus.loading, clearError: true));
    try {
      final detail = await _repository.detail(event.groupId);
      emit(state.copyWith(status: ReportDetailStatus.success, detail: detail));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: ReportDetailStatus.failure,
        errorMessage: e.message,
      ));
    }
  }

  Future<void> _onDeleted(
    ReportDetailDeleted event,
    Emitter<ReportDetailState> emit,
  ) async {
    emit(state.copyWith(deleting: true, clearError: true));
    try {
      await _repository.delete(event.groupId);
      emit(state.copyWith(deleting: false, deleted: true));
    } on ApiException catch (e) {
      emit(state.copyWith(deleting: false, errorMessage: e.message));
    }
  }
}
