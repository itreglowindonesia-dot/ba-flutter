part of 'attendance_request_list_bloc.dart';

enum RequestListStatus { initial, loading, success, failure }

class AttendanceRequestListState extends Equatable {
  final RequestListStatus status;
  final List<AttendanceRequest> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final String? errorMessage;

  const AttendanceRequestListState({
    this.status = RequestListStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.loadingMore = false,
    this.errorMessage,
  });

  AttendanceRequestListState copyWith({
    RequestListStatus? status,
    List<AttendanceRequest>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AttendanceRequestListState(
      status: status ?? this.status,
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props =>
      [status, items, page, hasMore, loadingMore, errorMessage];
}
