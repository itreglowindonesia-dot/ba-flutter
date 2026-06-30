import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/dashboard_repository.dart';
import '../../data/models/dashboard_summary.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc(this._repository) : super(const DashboardState()) {
    on<DashboardLoadRequested>(_onLoad);
    on<DashboardRefreshRequested>(_onRefresh);
  }

  final DashboardRepository _repository;

  Future<void> _onLoad(
    DashboardLoadRequested event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(status: DashboardStatus.loading, clearError: true));
    await _fetch(emit);
  }

  Future<void> _onRefresh(
    DashboardRefreshRequested event,
    Emitter<DashboardState> emit,
  ) async {
    // Refresh tanpa menampilkan shimmer penuh (data lama tetap terlihat).
    await _fetch(emit);
  }

  Future<void> _fetch(Emitter<DashboardState> emit) async {
    try {
      final summary = await _repository.getSummary();
      emit(state.copyWith(
        status: DashboardStatus.success,
        summary: summary,
        clearError: true,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: DashboardStatus.failure,
        errorMessage: e.message,
      ));
    }
  }
}
