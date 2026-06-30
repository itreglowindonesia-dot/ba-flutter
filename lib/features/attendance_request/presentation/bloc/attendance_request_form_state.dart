part of 'attendance_request_form_bloc.dart';

enum RefStatus { initial, loading, ready, failure }

class AttendanceRequestFormState extends Equatable {
  /// Status pemuatan data referensi (daftar outlet).
  final RefStatus refStatus;
  final List<NamedRef> outlets;
  final bool submitting;
  final String? successMessage;
  final String? errorMessage;

  const AttendanceRequestFormState({
    this.refStatus = RefStatus.initial,
    this.outlets = const [],
    this.submitting = false,
    this.successMessage,
    this.errorMessage,
  });

  AttendanceRequestFormState copyWith({
    RefStatus? refStatus,
    List<NamedRef>? outlets,
    bool? submitting,
    String? successMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return AttendanceRequestFormState(
      refStatus: refStatus ?? this.refStatus,
      outlets: outlets ?? this.outlets,
      submitting: submitting ?? this.submitting,
      successMessage:
          clearMessages ? null : (successMessage ?? this.successMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props =>
      [refStatus, outlets, submitting, successMessage, errorMessage];
}
