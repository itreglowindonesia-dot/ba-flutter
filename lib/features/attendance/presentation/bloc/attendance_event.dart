part of 'attendance_bloc.dart';

sealed class AttendanceEvent extends Equatable {
  const AttendanceEvent();

  @override
  List<Object?> get props => const [];
}

/// Muat / refresh status absensi hari ini.
class AttendanceStatusRequested extends AttendanceEvent {
  const AttendanceStatusRequested();
}

/// Submit check-in / check-out.
class AttendanceSubmitted extends AttendanceEvent {
  final String type;
  final int? outletId;
  final String latitude;
  final String longitude;
  final String photoBase64;

  const AttendanceSubmitted({
    required this.type,
    this.outletId,
    required this.latitude,
    required this.longitude,
    required this.photoBase64,
  });

  @override
  List<Object?> get props => [type, outletId, latitude, longitude];
}
