part of 'report_detail_bloc.dart';

enum ReportDetailStatus { initial, loading, success, failure }

class ReportDetailState extends Equatable {
  final ReportDetailStatus status;
  final ReportDetail? detail;
  final bool deleting;
  final bool deleted;
  final String? errorMessage;

  const ReportDetailState({
    this.status = ReportDetailStatus.initial,
    this.detail,
    this.deleting = false,
    this.deleted = false,
    this.errorMessage,
  });

  ReportDetailState copyWith({
    ReportDetailStatus? status,
    ReportDetail? detail,
    bool? deleting,
    bool? deleted,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReportDetailState(
      status: status ?? this.status,
      detail: detail ?? this.detail,
      deleting: deleting ?? this.deleting,
      deleted: deleted ?? this.deleted,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, detail, deleting, deleted, errorMessage];
}
