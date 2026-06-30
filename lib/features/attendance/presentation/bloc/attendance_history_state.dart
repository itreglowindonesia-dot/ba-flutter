part of 'attendance_history_bloc.dart';

enum HistoryStatus { initial, loading, success, failure }

class AttendanceHistoryState extends Equatable {
  final HistoryStatus status;
  final List<Attendance> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? errorMessage;
  final String? fromDate;
  final String? toDate;

  const AttendanceHistoryState({
    this.status = HistoryStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.errorMessage,
    this.fromDate,
    this.toDate,
  });

  bool get hasFilter => fromDate != null || toDate != null;

  AttendanceHistoryState copyWith({
    HistoryStatus? status,
    List<Attendance>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    String? errorMessage,
    String? fromDate,
    String? toDate,
    bool clearError = false,
    bool clearFilter = false,
  }) {
    return AttendanceHistoryState(
      status: status ?? this.status,
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fromDate: clearFilter ? null : (fromDate ?? this.fromDate),
      toDate: clearFilter ? null : (toDate ?? this.toDate),
    );
  }

  @override
  List<Object?> get props =>
      [status, items, page, hasMore, loadingMore, errorMessage, fromDate, toDate];
}
