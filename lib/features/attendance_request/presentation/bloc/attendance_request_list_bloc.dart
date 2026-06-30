import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/attendance_request_repository.dart';
import '../../data/models/attendance_request.dart';

part 'attendance_request_list_event.dart';
part 'attendance_request_list_state.dart';

class AttendanceRequestListBloc
    extends Bloc<AttendanceRequestListEvent, AttendanceRequestListState> {
  AttendanceRequestListBloc(this._repository)
      : super(const AttendanceRequestListState()) {
    on<AttendanceRequestListStarted>(_onStarted);
    on<AttendanceRequestListRefreshed>(_onRefreshed);
    on<AttendanceRequestListMoreRequested>(_onMore);
  }

  final AttendanceRequestRepository _repository;

  Future<void> _load(Emitter<AttendanceRequestListState> emit,
      {required int page}) async {
    final result = await _repository.list(page: page);
    final items =
        page == 1 ? result.items : [...state.items, ...result.items];
    emit(state.copyWith(
      status: RequestListStatus.success,
      items: items,
      page: page,
      hasMore: result.meta?.hasMore ?? false,
      loadingMore: false,
      clearError: true,
    ));
  }

  Future<void> _onStarted(
    AttendanceRequestListStarted event,
    Emitter<AttendanceRequestListState> emit,
  ) async {
    emit(state.copyWith(status: RequestListStatus.loading, clearError: true));
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(
          status: RequestListStatus.failure, errorMessage: e.message));
    }
  }

  Future<void> _onRefreshed(
    AttendanceRequestListRefreshed event,
    Emitter<AttendanceRequestListState> emit,
  ) async {
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(
          status: RequestListStatus.failure, errorMessage: e.message));
    }
  }

  Future<void> _onMore(
    AttendanceRequestListMoreRequested event,
    Emitter<AttendanceRequestListState> emit,
  ) async {
    if (!state.hasMore || state.loadingMore) return;
    emit(state.copyWith(loadingMore: true));
    try {
      await _load(emit, page: state.page + 1);
    } on ApiException catch (e) {
      emit(state.copyWith(loadingMore: false, errorMessage: e.message));
    }
  }
}
