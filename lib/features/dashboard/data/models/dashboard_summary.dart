import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/num_parse.dart';

/// Status absensi hari ini yang ditampilkan di kartu dashboard.
class AttendanceToday {
  final bool isDayOff;
  final bool checkedIn;
  final bool checkedOut;

  const AttendanceToday({
    this.isDayOff = false,
    this.checkedIn = false,
    this.checkedOut = false,
  });

  /// Sesuai kontrak: key `attendance` dengan field
  /// `has_checked_in_today` / `has_checked_out_today` / `is_day_off_today`.
  factory AttendanceToday.fromJson(Map<String, dynamic> json) => AttendanceToday(
        isDayOff: json['is_day_off_today'] == true || json['is_day_off'] == true,
        checkedIn:
            json['has_checked_in_today'] == true || json['checked_in'] == true,
        checkedOut:
            json['has_checked_out_today'] == true || json['checked_out'] == true,
      );
}

/// Absensi belum lengkap: check-in tanpa check-out di hari sebelumnya.
class IncompleteAttendance {
  final DateTime? date;
  final String time;

  const IncompleteAttendance({this.date, this.time = ''});

  factory IncompleteAttendance.fromJson(Map<String, dynamic> json) =>
      IncompleteAttendance(
        date: DateTime.tryParse(json['date'] as String? ?? ''),
        time: json['time'] as String? ?? '',
      );

  /// `07:45:00` -> `07:45`.
  String get timeShort => time.length >= 5 ? time.substring(0, 5) : time;
}

/// Peringatan absensi untuk banner dashboard (`alerts`).
class AttendanceAlerts {
  /// Pernah check-in tapi belum check-out (hari sebelumnya). `null` bila tidak.
  final IncompleteAttendance? incompleteAttendance;

  /// `true` jika kemarin (hari kerja, non day-off) sama sekali tidak absen.
  final bool missingAttendanceYesterday;

  const AttendanceAlerts({
    this.incompleteAttendance,
    this.missingAttendanceYesterday = false,
  });

  factory AttendanceAlerts.fromJson(Map<String, dynamic> json) =>
      AttendanceAlerts(
        incompleteAttendance:
            json['incomplete_attendance'] is Map<String, dynamic>
                ? IncompleteAttendance.fromJson(
                    json['incomplete_attendance'] as Map<String, dynamic>)
                : null,
        missingAttendanceYesterday:
            json['missing_attendance_yesterday'] == true,
      );

  bool get hasAny =>
      incompleteAttendance != null || missingAttendanceYesterday;
}

/// Ringkasan satu transaksi terbaru di dashboard.
///
/// Catatan kontrak: `outlet` di sini berupa **string** (bukan objek),
/// dan tidak menyertakan jumlah item.
class RecentReport {
  final String groupId;
  final DateTime? date;
  final String outletName;
  final double totalPrice;

  const RecentReport({
    required this.groupId,
    this.date,
    this.outletName = '-',
    this.totalPrice = 0,
  });

  factory RecentReport.fromJson(Map<String, dynamic> json) {
    final outlet = json['outlet'];
    return RecentReport(
      groupId: json['group_id'] as String? ?? '-',
      date: DateTime.tryParse(json['date'] as String? ?? ''),
      // outlet bisa string (kontrak) atau objek {id,name} (toleransi).
      outletName: outlet is Map
          ? (outlet['name'] as String? ?? '-')
          : (outlet as String? ?? '-'),
      totalPrice: asDouble(json['total_price']),
    );
  }
}

/// Ringkasan dashboard (`GET /dashboard`).
class DashboardSummary {
  final String? rbsName;
  final String? kamName;
  final int totalReportsMonth;
  final double totalSellOutMonth;
  final AttendanceToday attendanceToday;
  final AttendanceAlerts alerts;
  final List<RecentReport> recentReports;

  /// Distributor BA (dari /me/distributor) — ditampilkan di kartu dashboard.
  final NamedRef? distributor;

  /// Outlet/toko milik BA (dari /me/outlets).
  final List<NamedRef> outlets;

  const DashboardSummary({
    this.rbsName,
    this.kamName,
    this.totalReportsMonth = 0,
    this.totalSellOutMonth = 0,
    this.attendanceToday = const AttendanceToday(),
    this.alerts = const AttendanceAlerts(),
    this.recentReports = const [],
    this.distributor,
    this.outlets = const [],
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final attendance = json['attendance'];
    final reports = json['recent_reports'];

    return DashboardSummary(
      rbsName: json['rbs_name'] as String?,
      // Toleransi beberapa kemungkinan key KAM.
      kamName: json['kam_name'] as String? ?? json['kam'] as String?,
      totalReportsMonth: asInt(json['total_reports_month']),
      totalSellOutMonth: asDouble(json['total_sell_out_month']),
      attendanceToday: attendance is Map<String, dynamic>
          ? AttendanceToday.fromJson(attendance)
          : const AttendanceToday(),
      alerts: json['alerts'] is Map<String, dynamic>
          ? AttendanceAlerts.fromJson(json['alerts'] as Map<String, dynamic>)
          : const AttendanceAlerts(),
      recentReports: reports is List
          ? reports
              .whereType<Map<String, dynamic>>()
              .map(RecentReport.fromJson)
              .toList()
          : const [],
    );
  }

  DashboardSummary copyWith({
    NamedRef? distributor,
    List<NamedRef>? outlets,
    int? totalReportsMonth,
    double? totalSellOutMonth,
  }) {
    return DashboardSummary(
      rbsName: rbsName,
      kamName: kamName,
      totalReportsMonth: totalReportsMonth ?? this.totalReportsMonth,
      totalSellOutMonth: totalSellOutMonth ?? this.totalSellOutMonth,
      attendanceToday: attendanceToday,
      alerts: alerts,
      recentReports: recentReports,
      distributor: distributor ?? this.distributor,
      outlets: outlets ?? this.outlets,
    );
  }
}
