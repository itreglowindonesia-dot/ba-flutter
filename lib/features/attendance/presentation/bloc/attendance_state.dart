part of 'attendance_bloc.dart';

enum AttendanceLoad { initial, loading, success, failure }

class AttendanceState extends Equatable {
  final AttendanceLoad status;
  final AttendanceStatus? data;
  final bool submitting;
  final String? errorMessage;
  final String? successMessage;

  const AttendanceState({
    this.status = AttendanceLoad.initial,
    this.data,
    this.submitting = false,
    this.errorMessage,
    this.successMessage,
  });

  bool get hasData => data != null;

  AttendanceState copyWith({
    AttendanceLoad? status,
    AttendanceStatus? data,
    bool? submitting,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AttendanceState(
      status: status ?? this.status,
      data: data ?? this.data,
      submitting: submitting ?? this.submitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props =>
      [status, data, submitting, errorMessage, successMessage];
}
