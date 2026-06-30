part of 'attendance_request_list_bloc.dart';

sealed class AttendanceRequestListEvent extends Equatable {
  const AttendanceRequestListEvent();

  @override
  List<Object?> get props => const [];
}

class AttendanceRequestListStarted extends AttendanceRequestListEvent {
  const AttendanceRequestListStarted();
}

class AttendanceRequestListRefreshed extends AttendanceRequestListEvent {
  const AttendanceRequestListRefreshed();
}

class AttendanceRequestListMoreRequested extends AttendanceRequestListEvent {
  const AttendanceRequestListMoreRequested();
}
