part of 'attendance_request_form_bloc.dart';

sealed class AttendanceRequestFormEvent extends Equatable {
  const AttendanceRequestFormEvent();

  @override
  List<Object?> get props => const [];
}

class AttendanceRequestFormStarted extends AttendanceRequestFormEvent {
  const AttendanceRequestFormStarted();
}

class AttendanceRequestFormSubmitted extends AttendanceRequestFormEvent {
  final String type;
  final String reason;
  final String? date;
  final String? time;
  final NamedRef? outlet;
  final String? photoPath;

  const AttendanceRequestFormSubmitted({
    required this.type,
    required this.reason,
    this.date,
    this.time,
    this.outlet,
    this.photoPath,
  });

  @override
  List<Object?> get props => [type, reason, date, time, outlet, photoPath];
}
