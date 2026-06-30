part of 'reports_list_bloc.dart';

enum ReportsListStatus { initial, loading, success, failure }

class ReportsListState extends Equatable {
  final ReportsListStatus status;
  final List<ReportGroup> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? errorMessage;

  // Filter aktif.
  final String? fromDate;
  final String? toDate;
  final int? outletId;

  const ReportsListState({
    this.status = ReportsListStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.errorMessage,
    this.fromDate,
    this.toDate,
    this.outletId,
  });

  bool get hasFilter =>
      fromDate != null || toDate != null || outletId != null;

  ReportsListState copyWith({
    ReportsListStatus? status,
    List<ReportGroup>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    String? errorMessage,
    String? fromDate,
    String? toDate,
    int? outletId,
    bool clearError = false,
    bool clearFilter = false,
  }) {
    return ReportsListState(
      status: status ?? this.status,
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fromDate: clearFilter ? null : (fromDate ?? this.fromDate),
      toDate: clearFilter ? null : (toDate ?? this.toDate),
      outletId: clearFilter ? null : (outletId ?? this.outletId),
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        page,
        hasMore,
        loadingMore,
        errorMessage,
        fromDate,
        toDate,
        outletId,
      ];
}
