import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/media_url.dart';

/// Satu catatan absensi (dipakai untuk riwayat & detail).
class Attendance {
  final int id;

  /// `check-in` atau `check-out`.
  final String type;
  final DateTime? date;
  final String time;

  /// `present`, `late`, dll.
  final String status;
  final int lateMinutes;
  final String? latitude;
  final String? longitude;
  final String? photoUrl;
  final NamedRef? outlet;
  final DateTime? createdAt;

  const Attendance({
    this.id = 0,
    this.type = '',
    this.date,
    this.time = '',
    this.status = '',
    this.lateMinutes = 0,
    this.latitude,
    this.longitude,
    this.photoUrl,
    this.outlet,
    this.createdAt,
  });

  bool get isCheckIn => type == 'check-in';
  bool get hasLocation => latitude != null && longitude != null;

  factory Attendance.fromJson(Map<String, dynamic> json) => Attendance(
        id: (json['id'] as num?)?.toInt() ?? 0,
        type: json['type'] as String? ?? '',
        date: DateTime.tryParse(json['date'] as String? ?? ''),
        time: json['time'] as String? ?? '',
        status: json['status'] as String? ?? '',
        lateMinutes: (json['late_minutes'] as num?)?.toInt() ?? 0,
        latitude: json['latitude']?.toString(),
        longitude: json['longitude']?.toString(),
        photoUrl: absoluteMediaUrl(
            (json['photo_url'] ?? json['photo']) as String?),
        outlet: NamedRef.fromJsonOrNull(json['outlet']),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );

  /// `08:00:00` -> `08:00`.
  String get timeShort => time.length >= 5 ? time.substring(0, 5) : time;
}
