import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/attendance_repository.dart';
import '../../data/models/attendance.dart';

part 'attendance_history_event.dart';
part 'attendance_history_state.dart';

class AttendanceHistoryBloc
    extends Bloc<AttendanceHistoryEvent, AttendanceHistoryState> {
  AttendanceHistoryBloc(this._repository)
      : super(const AttendanceHistoryState()) {
    on<AttendanceHistoryStarted>(_onStarted);
    on<AttendanceHistoryRefreshed>(_onRefreshed);
    on<AttendanceHistoryMoreRequested>(_onMore);
    on<AttendanceHistoryFilterApplied>(_onFilter);
  }

  final AttendanceRepository _repository;

  Future<void> _load(Emitter<AttendanceHistoryState> emit,
      {required int page}) async {
    final result = await _repository.history(
      page: page,
      fromDate: state.fromDate,
      toDate: state.toDate,
    );
    final items =
        page == 1 ? result.items : [...state.items, ...result.items];
    emit(state.copyWith(
      status: HistoryStatus.success,
      items: items,
      page: page,
      hasMore: result.meta?.hasMore ?? false,
      loadingMore: false,
      clearError: true,
    ));
  }

  Future<void> _onStarted(
    AttendanceHistoryStarted event,
    Emitter<AttendanceHistoryState> emit,
  ) async {
    emit(state.copyWith(status: HistoryStatus.loading, clearError: true));
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(status: HistoryStatus.failure, errorMessage: e.message));
    }
  }

  Future<void> _onRefreshed(
    AttendanceHistoryRefreshed event,
    Emitter<AttendanceHistoryState> emit,
  ) async {
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(status: HistoryStatus.failure, errorMessage: e.message));
    }
  }

  Future<void> _onMore(
    AttendanceHistoryMoreRequested event,
    Emitter<AttendanceHistoryState> emit,
  ) async {
    if (!state.hasMore || state.loadingMore) return;
    emit(state.copyWith(loadingMore: true));
    try {
      await _load(emit, page: state.page + 1);
    } on ApiException catch (e) {
      emit(state.copyWith(loadingMore: false, errorMessage: e.message));
    }
  }

  Future<void> _onFilter(
    AttendanceHistoryFilterApplied event,
    Emitter<AttendanceHistoryState> emit,
  ) async {
    emit(state.copyWith(
      status: HistoryStatus.loading,
      fromDate: event.fromDate,
      toDate: event.toDate,
      clearFilter: event.clear,
      clearError: true,
    ));
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(status: HistoryStatus.failure, errorMessage: e.message));
    }
  }
}
