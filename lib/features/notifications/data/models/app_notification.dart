import 'dart:convert';

/// Satu item notifikasi (`GET /notifications`).
class AppNotification {
  final String id;
  final String type;
  final String message;
  final DateTime? readAt;
  final DateTime? createdAt;

  // Field tambahan untuk `MissedAttendanceNotification` (lupa check-out / Alpha).
  /// ID `AttendanceRequest` yang otomatis dibuat sistem untuk pelanggaran ini.
  final int? requestId;

  /// Jenis absensi terkait: `check-in` | `check-out`.
  final String? attendanceType;

  /// Tanggal pelanggaran absensi.
  final DateTime? date;

  /// `Alpha` | `Tidak Check-out`.
  final String? reason;

  /// Status hasil approval untuk `AttendanceRequestProcessed` bila dikirim
  /// backend (mis. `approved`/`rejected`/`disetujui`/`ditolak`).
  final String? status;

  const AppNotification({
    required this.id,
    this.type = '',
    this.message = '',
    this.readAt,
    this.createdAt,
    this.requestId,
    this.attendanceType,
    this.date,
    this.reason,
    this.status,
  });

  bool get isUnread => readAt == null;

  bool get isMissedAttendance => type == 'MissedAttendanceNotification';

  bool get _isProcessed => type == 'AttendanceRequestProcessed';

  /// Pengajuan disetujui (deteksi dari `status` atau teks pesan).
  bool get isApproved {
    if (!_isProcessed) return false;
    final s = (status ?? '').toLowerCase();
    if (s.contains('approve') || s.contains('setuju') || s.contains('terima')) {
      return true;
    }
    final m = message.toLowerCase();
    return m.contains('disetujui') ||
        m.contains('diterima') ||
        m.contains('approved');
  }

  /// Pengajuan ditolak (deteksi dari `status` atau teks pesan).
  bool get isRejected {
    if (!_isProcessed) return false;
    final s = (status ?? '').toLowerCase();
    if (s.contains('reject') || s.contains('tolak')) return true;
    final m = message.toLowerCase();
    return m.contains('ditolak') || m.contains('rejected');
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    var data = json['data'];
    // Sebagian backend mengirim `data` sebagai string JSON → decode dulu.
    if (data is String && data.trimLeft().startsWith('{')) {
      try {
        data = jsonDecode(data);
      } catch (_) {/* biarkan sebagai string */}
    }
    final map = data is Map ? data : const {};

    String message = '';
    if (map.isNotEmpty) {
      message = map['message'] as String? ??
          map['title'] as String? ??
          map['body'] as String? ??
          '';
    } else if (data is String) {
      message = data;
    }
    // Fallback: kadang message ada di level atas.
    if (message.isEmpty) {
      message = json['message'] as String? ?? json['title'] as String? ?? '';
    }

    return AppNotification(
      id: json['id']?.toString() ?? '',
      type: json['type'] as String? ?? '',
      message: message,
      readAt: DateTime.tryParse(json['read_at'] as String? ?? ''),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      requestId: (map['request_id'] as num?)?.toInt(),
      attendanceType: map['type'] as String?,
      date: DateTime.tryParse(map['date'] as String? ?? ''),
      reason: map['reason'] as String?,
      status: map['status'] as String?,
    );
  }
}
