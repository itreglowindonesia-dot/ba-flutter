part of 'report_form_bloc.dart';

enum ReportFormStatus { initial, loading, ready, failure }

class ReportFormState extends Equatable {
  final ReportFormStatus status;
  final NamedRef? distributor;
  final List<NamedRef> outlets;
  final List<NamedRef> provinces;
  final List<NamedRef> brands;
  final Map<int, List<NamedRef>> citiesByProvince;
  final Map<int, List<ProductRef>> productsByBrand;

  final bool submitting;
  final String? successMessage;
  final String? errorMessage;
  final Map<String, List<String>>? fieldErrors;

  const ReportFormState({
    this.status = ReportFormStatus.initial,
    this.distributor,
    this.outlets = const [],
    this.provinces = const [],
    this.brands = const [],
    this.citiesByProvince = const {},
    this.productsByBrand = const {},
    this.submitting = false,
    this.successMessage,
    this.errorMessage,
    this.fieldErrors,
  });

  List<NamedRef> citiesOf(int? provinceId) =>
      provinceId == null ? const [] : (citiesByProvince[provinceId] ?? const []);

  List<ProductRef> productsOf(int? brandId) =>
      brandId == null ? const [] : (productsByBrand[brandId] ?? const []);

  ReportFormState copyWith({
    ReportFormStatus? status,
    NamedRef? distributor,
    List<NamedRef>? outlets,
    List<NamedRef>? provinces,
    List<NamedRef>? brands,
    Map<int, List<NamedRef>>? citiesByProvince,
    Map<int, List<ProductRef>>? productsByBrand,
    bool? submitting,
    String? successMessage,
    String? errorMessage,
    Map<String, List<String>>? fieldErrors,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return ReportFormState(
      status: status ?? this.status,
      distributor: distributor ?? this.distributor,
      outlets: outlets ?? this.outlets,
      provinces: provinces ?? this.provinces,
      brands: brands ?? this.brands,
      citiesByProvince: citiesByProvince ?? this.citiesByProvince,
      productsByBrand: productsByBrand ?? this.productsByBrand,
      submitting: submitting ?? this.submitting,
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors: clearError ? null : (fieldErrors ?? this.fieldErrors),
    );
  }

  @override
  List<Object?> get props => [
        status,
        distributor,
        outlets,
        provinces,
        brands,
        citiesByProvince,
        productsByBrand,
        submitting,
        successMessage,
        errorMessage,
        fieldErrors,
      ];
}
