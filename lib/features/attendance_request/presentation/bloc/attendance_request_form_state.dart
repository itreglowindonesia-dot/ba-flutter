part of 'attendance_request_form_bloc.dart';

enum RefStatus { initial, loading, ready, failure }

class AttendanceRequestFormState extends Equatable {
  /// Status pemuatan data referensi (daftar outlet).
  final RefStatus refStatus;
  final List<NamedRef> outlets;

  /// Pengajuan yang sudah ada milik BA — dipakai mencegah duplikat pengajuan
  /// dengan tipe & tanggal yang sama.
  final List<AttendanceRequest> existingRequests;
  final bool submitting;
  final String? successMessage;
  final String? errorMessage;

  const AttendanceRequestFormState({
    this.refStatus = RefStatus.initial,
    this.outlets = const [],
    this.existingRequests = const [],
    this.submitting = false,
    this.successMessage,
    this.errorMessage,
  });

  AttendanceRequestFormState copyWith({
    RefStatus? refStatus,
    List<NamedRef>? outlets,
    List<AttendanceRequest>? existingRequests,
    bool? submitting,
    String? successMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return AttendanceRequestFormState(
      refStatus: refStatus ?? this.refStatus,
      outlets: outlets ?? this.outlets,
      existingRequests: existingRequests ?? this.existingRequests,
      submitting: submitting ?? this.submitting,
      successMessage:
          clearMessages ? null : (successMessage ?? this.successMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }

  /// `true` bila sudah ada pengajuan bertipe [type] pada [date] yang masih
  /// berlaku (status `pending`/`approved`). Pengajuan yang `rejected` TIDAK
  /// menghalangi — user boleh mengajukan ulang.
  bool hasConflict(String type, DateTime date) {
    return existingRequests.any((r) =>
        r.type == type &&
        r.date != null &&
        r.date!.year == date.year &&
        r.date!.month == date.month &&
        r.date!.day == date.day &&
        (r.status == 'pending' || r.status == 'approved'));
  }

  @override
  List<Object?> get props => [
        refStatus,
        outlets,
        existingRequests,
        submitting,
        successMessage,
        errorMessage,
      ];
}
