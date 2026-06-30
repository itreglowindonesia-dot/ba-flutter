part of 'reports_list_bloc.dart';

sealed class ReportsListEvent extends Equatable {
  const ReportsListEvent();

  @override
  List<Object?> get props => const [];
}

class ReportsListStarted extends ReportsListEvent {
  const ReportsListStarted();
}

class ReportsListRefreshed extends ReportsListEvent {
  const ReportsListRefreshed();
}

class ReportsListMoreRequested extends ReportsListEvent {
  const ReportsListMoreRequested();
}

/// Terapkan filter rentang tanggal & outlet. [clear] mengosongkan semua filter.
class ReportsListFilterApplied extends ReportsListEvent {
  final String? fromDate;
  final String? toDate;
  final int? outletId;
  final bool clear;

  const ReportsListFilterApplied({
    this.fromDate,
    this.toDate,
    this.outletId,
    this.clear = false,
  });

  @override
  List<Object?> get props => [fromDate, toDate, outletId, clear];
}
