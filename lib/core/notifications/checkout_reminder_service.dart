import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Menjadwalkan notifikasi lokal pengingat check-out menjelang jam tutup
/// window absensi (`attendance_end_time`), agar user tidak terlewat.
///
/// Zona waktu dipatok ke `Asia/Jakarta` mengikuti kontrak API (jam window
/// dikirim dalam WIB).
class CheckoutReminderService {
  CheckoutReminderService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'checkout_reminder';
  static const _channelName = 'Pengingat Check-out';

  /// Berapa menit sebelum jam tutup window untuk mengingatkan.
  static const _leadMinutes = [30, 10];

  /// Basis ID notifikasi (satu per lead).
  static const _baseId = 9100;

  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
    _ready = true;
  }

  /// Minta izin notifikasi (Android 13+) & exact alarm (Android 12+).
  Future<void> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  /// Jadwalkan pengingat sebelum [endHHmm] (mis. "17:00") hari ini.
  /// Selalu membatalkan jadwal lama lebih dulu (idempoten).
  Future<void> scheduleBeforeWindowEnd(String endHHmm) async {
    await init();
    await cancel();

    final parts = endHHmm.split(':');
    if (parts.length < 2) return;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return;

    final now = tz.TZDateTime.now(tz.local);
    final end = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription:
            'Mengingatkan check-out sebelum jam kerja berakhir.',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    for (var i = 0; i < _leadMinutes.length; i++) {
      final lead = _leadMinutes[i];
      final when = end.subtract(Duration(minutes: lead));
      if (!when.isAfter(now)) continue; // sudah lewat → lewati
      await _plugin.zonedSchedule(
        _baseId + i,
        'Jangan lupa check-out',
        'Jam kerja berakhir pukul $endHHmm. Segera check-out ($lead menit lagi).',
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  /// Uji coba: jadwalkan satu notifikasi [after] dari sekarang untuk
  /// memastikan jalur penjadwalan (timezone + exact alarm + receiver) bekerja.
  Future<void> scheduleTest({
    Duration after = const Duration(seconds: 15),
  }) async {
    await init();
    final when = tz.TZDateTime.now(tz.local).add(after);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription:
            'Mengingatkan check-out sebelum jam kerja berakhir.',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await _plugin.zonedSchedule(
      _baseId + 99,
      'Tes pengingat check-out',
      'Notifikasi terjadwal berhasil muncul ✅',
      when,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Batalkan semua pengingat check-out.
  Future<void> cancel() async {
    for (var i = 0; i < _leadMinutes.length; i++) {
      await _plugin.cancel(_baseId + i);
    }
  }
}
