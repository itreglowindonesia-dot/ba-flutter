part of 'report_form_bloc.dart';

sealed class ReportFormEvent extends Equatable {
  const ReportFormEvent();

  @override
  List<Object?> get props => const [];
}

/// Muat data referensi awal (distributor, outlets, provinces, brands).
class ReportFormStarted extends ReportFormEvent {
  const ReportFormStarted();
}

/// Provinsi dipilih → muat kota.
class ReportFormProvinceSelected extends ReportFormEvent {
  final int provinceId;
  const ReportFormProvinceSelected(this.provinceId);

  @override
  List<Object?> get props => [provinceId];
}

/// Brand dipilih pada sebuah baris item → muat produk.
class ReportFormBrandSelected extends ReportFormEvent {
  final int brandId;
  const ReportFormBrandSelected(this.brandId);

  @override
  List<Object?> get props => [brandId];
}

/// Submit laporan. [groupId] non-null berarti mode edit (PUT).
class ReportFormSubmitted extends ReportFormEvent {
  final ReportPayload payload;
  final String? groupId;

  const ReportFormSubmitted(this.payload, {this.groupId});

  @override
  List<Object?> get props => [groupId];
}
