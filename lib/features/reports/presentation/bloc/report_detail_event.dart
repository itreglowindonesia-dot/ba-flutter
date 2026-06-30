part of 'report_detail_bloc.dart';

sealed class ReportDetailEvent extends Equatable {
  const ReportDetailEvent();

  @override
  List<Object?> get props => const [];
}

class ReportDetailRequested extends ReportDetailEvent {
  final String groupId;
  const ReportDetailRequested(this.groupId);

  @override
  List<Object?> get props => [groupId];
}

class ReportDetailDeleted extends ReportDetailEvent {
  final String groupId;
  const ReportDetailDeleted(this.groupId);

  @override
  List<Object?> get props => [groupId];
}
