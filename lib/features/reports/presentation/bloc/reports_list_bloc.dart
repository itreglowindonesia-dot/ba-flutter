import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/models/report_group.dart';
import '../../data/reports_repository.dart';

part 'reports_list_event.dart';
part 'reports_list_state.dart';

class ReportsListBloc extends Bloc<ReportsListEvent, ReportsListState> {
  ReportsListBloc(this._repository) : super(const ReportsListState()) {
    on<ReportsListStarted>(_onStarted);
    on<ReportsListRefreshed>(_onRefreshed);
    on<ReportsListMoreRequested>(_onMore);
    on<ReportsListFilterApplied>(_onFilter);
  }

  final ReportsRepository _repository;

  Future<void> _load(Emitter<ReportsListState> emit, {required int page}) async {
    final result = await _repository.list(
      page: page,
      fromDate: state.fromDate,
      toDate: state.toDate,
      outletId: state.outletId,
    );
    final items = page == 1
        ? result.items
        : [...state.items, ...result.items];
    emit(state.copyWith(
      status: ReportsListStatus.success,
      items: items,
      page: page,
      hasMore: result.meta?.hasMore ?? false,
      loadingMore: false,
      clearError: true,
    ));
  }

  Future<void> _onStarted(
    ReportsListStarted event,
    Emitter<ReportsListState> emit,
  ) async {
    emit(state.copyWith(status: ReportsListStatus.loading, clearError: true));
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: ReportsListStatus.failure,
        errorMessage: e.message,
      ));
    }
  }

  Future<void> _onRefreshed(
    ReportsListRefreshed event,
    Emitter<ReportsListState> emit,
  ) async {
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: ReportsListStatus.failure,
        errorMessage: e.message,
      ));
    }
  }

  Future<void> _onMore(
    ReportsListMoreRequested event,
    Emitter<ReportsListState> emit,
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
    ReportsListFilterApplied event,
    Emitter<ReportsListState> emit,
  ) async {
    emit(state.copyWith(
      status: ReportsListStatus.loading,
      fromDate: event.fromDate,
      toDate: event.toDate,
      outletId: event.outletId,
      clearFilter: event.clear,
      clearError: true,
    ));
    try {
      await _load(emit, page: 1);
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: ReportsListStatus.failure,
        errorMessage: e.message,
      ));
    }
  }
}
