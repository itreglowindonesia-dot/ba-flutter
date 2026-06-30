import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import 'models/app_notification.dart';
import 'notifications_api_service.dart';

class NotificationsRepository {
  NotificationsRepository(this._api);

  final NotificationsApiService _api;

  // State mock: daftar notifikasi in-memory agar "tandai dibaca" terlihat efeknya.
  List<AppNotification>? _mockStore;

  Future<List<AppNotification>> list() async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return _mockStore ??= _seedMock();
    }
    try {
      final json = await _api.list();
      // Toleransi bentuk respons: { data: [...] } | { notifications: [...] }
      // | { data: { data: [...] } } (paginator) | langsung [...].
      final raw = json['data'] ?? json['notifications'];
      final list = raw is List
          ? raw
          : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> markAllRead() async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final now = DateTime.now();
      _mockStore = (_mockStore ?? _seedMock())
          .map((n) => AppNotification(
                id: n.id,
                type: n.type,
                message: n.message,
                readAt: n.readAt ?? now,
                createdAt: n.createdAt,
              ))
          .toList();
      return;
    }
    try {
      await _api.markAllRead();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  List<AppNotification> _seedMock() {
    final now = DateTime(2026, 6, 29, 9);
    return [
      AppNotification(
        id: 'n1',
        type: 'AttendanceRequestProcessed',
        message: 'Pengajuan day-off Anda disetujui.',
        readAt: null,
        createdAt: now.subtract(const Duration(minutes: 20)),
      ),
      AppNotification(
        id: 'n2',
        type: 'AttendanceRequestProcessed',
        message: 'Pengajuan check-in tanggal 27 Jun ditolak: foto tidak jelas.',
        readAt: null,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      AppNotification(
        id: 'n3',
        type: 'ReportReminder',
        message: 'Jangan lupa input laporan penjualan hari ini.',
        readAt: now.subtract(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
