part of 'attendance_history_bloc.dart';

sealed class AttendanceHistoryEvent extends Equatable {
  const AttendanceHistoryEvent();

  @override
  List<Object?> get props => const [];
}

class AttendanceHistoryStarted extends AttendanceHistoryEvent {
  const AttendanceHistoryStarted();
}

class AttendanceHistoryRefreshed extends AttendanceHistoryEvent {
  const AttendanceHistoryRefreshed();
}

class AttendanceHistoryMoreRequested extends AttendanceHistoryEvent {
  const AttendanceHistoryMoreRequested();
}

/// Filter rentang tanggal. [clear] mengosongkan filter.
class AttendanceHistoryFilterApplied extends AttendanceHistoryEvent {
  final String? fromDate;
  final String? toDate;
  final bool clear;

  const AttendanceHistoryFilterApplied({
    this.fromDate,
    this.toDate,
    this.clear = false,
  });

  @override
  List<Object?> get props => [fromDate, toDate, clear];
}
