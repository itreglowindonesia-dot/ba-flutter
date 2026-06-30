import '../../../../core/models/named_ref.dart';

/// Satu pengajuan absensi manual / day-off (dipakai pada daftar riwayat).
class AttendanceRequest {
  final int id;

  /// `check-in`, `check-out`, atau `day-off`.
  final String type;
  final DateTime? date;
  final String time;
  final String reason;

  /// `pending`, `approved`, `rejected`.
  final String status;
  final String? adminNote;
  final String? photoUrl;
  final NamedRef? outlet;
  final DateTime? createdAt;

  const AttendanceRequest({
    this.id = 0,
    this.type = '',
    this.date,
    this.time = '',
    this.reason = '',
    this.status = 'pending',
    this.adminNote,
    this.photoUrl,
    this.outlet,
    this.createdAt,
  });

  bool get isDayOff => type == 'day-off';
  bool get isPending => status == 'pending';

  /// Label tipe yang ramah pengguna.
  String get typeLabel => switch (type) {
        'check-in' => 'Check-in',
        'check-out' => 'Check-out',
        'day-off' => 'Day-off',
        _ => type,
      };

  /// `08:00:00` -> `08:00`.
  String get timeShort => time.length >= 5 ? time.substring(0, 5) : time;

  factory AttendanceRequest.fromJson(Map<String, dynamic> json) =>
      AttendanceRequest(
        id: (json['id'] as num?)?.toInt() ?? 0,
        type: json['type'] as String? ?? '',
        date: DateTime.tryParse(json['date'] as String? ?? ''),
        time: json['time'] as String? ?? '',
        reason: json['reason'] as String? ?? '',
        status: json['status'] as String? ?? 'pending',
        adminNote: json['admin_note'] as String?,
        photoUrl: json['photo_url'] as String?,
        outlet: NamedRef.fromJsonOrNull(json['outlet']),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );
}
