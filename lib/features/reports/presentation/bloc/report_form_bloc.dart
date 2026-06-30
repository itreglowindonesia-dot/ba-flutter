import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/models/product_ref.dart';
import '../../data/models/report_payload.dart';
import '../../data/reports_repository.dart';

part 'report_form_event.dart';
part 'report_form_state.dart';

/// Mengelola data referensi (cascading) & submit form laporan.
class ReportFormBloc extends Bloc<ReportFormEvent, ReportFormState> {
  ReportFormBloc(this._repository) : super(const ReportFormState()) {
    on<ReportFormStarted>(_onStarted);
    on<ReportFormProvinceSelected>(_onProvince);
    on<ReportFormBrandSelected>(_onBrand);
    on<ReportFormSubmitted>(_onSubmit);
  }

  final ReportsRepository _repository;

  Future<void> _onStarted(
    ReportFormStarted event,
    Emitter<ReportFormState> emit,
  ) async {
    emit(state.copyWith(status: ReportFormStatus.loading, clearError: true));
    try {
      final results = await Future.wait([
        _repository.distributor(),
        _repository.outlets(),
        _repository.provinces(),
        _repository.brands(),
      ]);
      emit(state.copyWith(
        status: ReportFormStatus.ready,
        distributor: results[0] as NamedRef,
        outlets: results[1] as List<NamedRef>,
        provinces: results[2] as List<NamedRef>,
        brands: results[3] as List<NamedRef>,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: ReportFormStatus.failure,
        errorMessage: e.message,
      ));
    }
  }

  Future<void> _onProvince(
    ReportFormProvinceSelected event,
    Emitter<ReportFormState> emit,
  ) async {
    if (state.citiesByProvince.containsKey(event.provinceId)) return;
    try {
      final cities = await _repository.cities(event.provinceId);
      emit(state.copyWith(
        citiesByProvince: {...state.citiesByProvince, event.provinceId: cities},
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(errorMessage: e.message));
    }
  }

  Future<void> _onBrand(
    ReportFormBrandSelected event,
    Emitter<ReportFormState> emit,
  ) async {
    if (state.productsByBrand.containsKey(event.brandId)) return;
    try {
      final products = await _repository.products(event.brandId);
      emit(state.copyWith(
        productsByBrand: {...state.productsByBrand, event.brandId: products},
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(errorMessage: e.message));
    }
  }

  Future<void> _onSubmit(
    ReportFormSubmitted event,
    Emitter<ReportFormState> emit,
  ) async {
    emit(state.copyWith(submitting: true, clearError: true, clearSuccess: true));
    try {
      final message = event.groupId == null
          ? await _repository.create(event.payload)
          : await _repository.update(event.groupId!, event.payload);
      emit(state.copyWith(submitting: false, successMessage: message));
    } on ApiException catch (e) {
      emit(state.copyWith(
        submitting: false,
        errorMessage: e.message,
        fieldErrors: e.errors,
      ));
    }
  }
}
