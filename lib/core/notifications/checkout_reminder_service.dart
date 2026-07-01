import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Menjadwalkan notifikasi lokal seputar absensi:
/// - Pengingat **check-in** 8 menit sebelum window absensi dibuka.
/// - Notifikasi saat **check-out sudah bisa** dilakukan (minimal jam kerja
///   terpenuhi).
/// - Pengingat **check-out** menjelang jam tutup window (`attendance_end_time`).
///
/// Zona waktu dipatok ke `Asia/Jakarta` mengikuti kontrak API (jam window
/// dikirim dalam WIB).
class CheckoutReminderService {
  CheckoutReminderService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  // --- Channel check-out (pengingat menjelang tutup + siap check-out) ---
  static const _checkoutChannelId = 'checkout_reminder';
  static const _checkoutChannelName = 'Pengingat Check-out';
  static const _checkoutChannelDesc =
      'Mengingatkan check-out saat sudah bisa & sebelum jam kerja berakhir.';

  // --- Channel check-in (pengingat menjelang window buka) ---
  static const _checkinChannelId = 'checkin_reminder';
  static const _checkinChannelName = 'Pengingat Check-in';
  static const _checkinChannelDesc =
      'Mengingatkan check-in menjelang jam absensi dibuka.';

  /// Berapa menit sebelum jam tutup window untuk mengingatkan check-out.
  static const _endLeadMinutes = [30, 10];

  /// Berapa menit sebelum window buka untuk mengingatkan check-in.
  static const _checkInLeadMinutes = 8;

  // ID notifikasi per kategori (agar bisa dibatalkan terpisah).
  static const _idWindowEndBase = 9100; // + index (lihat _endLeadMinutes)
  static const _idCheckoutAvailable = 9110;
  static const _idCheckIn = 9120;
  static const _idTest = 9199;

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
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  NotificationDetails _details({
    required String channelId,
    required String channelName,
    required String channelDesc,
  }) => NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: Importance.max,
      priority: Priority.high,
    ),
  );

  /// Bangun waktu hari ini pukul [hhmm] (`HH:MM`) di zona `Asia/Jakarta`.
  /// Null bila format tidak valid.
  tz.TZDateTime? _todayAt(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = tz.TZDateTime.now(tz.local);
    return tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
  }

  /// Jadwalkan pengingat check-in [leadMinutes] menit sebelum window buka
  /// ([startHHmm], mis. "08:00"). Dilewati bila waktunya sudah lewat.
  Future<void> scheduleCheckInReminder(
    String startHHmm, {
    int leadMinutes = _checkInLeadMinutes,
  }) async {
    await init();
    final start = _todayAt(startHHmm);
    if (start == null) return;

    final when = start.subtract(Duration(minutes: leadMinutes));
    final now = tz.TZDateTime.now(tz.local);
    if (!when.isAfter(now)) return; // sudah lewat → lewati

    await _plugin.zonedSchedule(
      _idCheckIn,
      'Absensi segera dimulai',
      'Check-in dibuka pukul $startHHmm. Bersiaplah, '
          '$leadMinutes menit lagi.',
      when,
      _details(
        channelId: _checkinChannelId,
        channelName: _checkinChannelName,
        channelDesc: _checkinChannelDesc,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Jadwalkan notifikasi saat check-out mulai diizinkan pada [target]
  /// (waktu wall-clock WIB). Dilewati bila waktunya sudah lewat.
  Future<void> scheduleCheckoutAvailable(DateTime target) async {
    await init();
    final when = tz.TZDateTime(
      tz.local,
      target.year,
      target.month,
      target.day,
      target.hour,
      target.minute,
      target.second,
    );
    final now = tz.TZDateTime.now(tz.local);
    if (!when.isAfter(now)) return; // sudah lewat → lewati

    await _plugin.zonedSchedule(
      _idCheckoutAvailable,
      'Check-out sudah bisa',
      'Anda sudah memenuhi minimal jam kerja. Silakan lakukan check-out.',
      when,
      _details(
        channelId: _checkoutChannelId,
        channelName: _checkoutChannelName,
        channelDesc: _checkoutChannelDesc,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Jadwalkan pengingat sebelum [endHHmm] (mis. "17:00") hari ini.
  Future<void> scheduleBeforeWindowEnd(String endHHmm) async {
    await init();
    final end = _todayAt(endHHmm);
    if (end == null) return;

    final now = tz.TZDateTime.now(tz.local);
    final details = _details(
      channelId: _checkoutChannelId,
      channelName: _checkoutChannelName,
      channelDesc: _checkoutChannelDesc,
    );

    for (var i = 0; i < _endLeadMinutes.length; i++) {
      final lead = _endLeadMinutes[i];
      final when = end.subtract(Duration(minutes: lead));
      if (!when.isAfter(now)) continue; // sudah lewat → lewati
      await _plugin.zonedSchedule(
        _idWindowEndBase + i,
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
    await _plugin.zonedSchedule(
      _idTest,
      'Tes pengingat absensi',
      'Notifikasi terjadwal berhasil muncul ✅',
      when,
      _details(
        channelId: _checkoutChannelId,
        channelName: _checkoutChannelName,
        channelDesc: _checkoutChannelDesc,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Uji coba: tampilkan contoh notifikasi **check-in** [after] dari sekarang.
  Future<void> scheduleTestCheckIn({
    Duration after = const Duration(seconds: 10),
  }) async {
    await init();
    final when = tz.TZDateTime.now(tz.local).add(after);
    await _plugin.zonedSchedule(
      _idCheckIn,
      'Absensi segera dimulai',
      '(TES) Sebentar lagi jam check-in dibuka. Bersiaplah.',
      when,
      _details(
        channelId: _checkinChannelId,
        channelName: _checkinChannelName,
        channelDesc: _checkinChannelDesc,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Uji coba: tampilkan contoh notifikasi **check-out sudah bisa** [after]
  /// dari sekarang.
  Future<void> scheduleTestCheckoutAvailable({
    Duration after = const Duration(seconds: 10),
  }) async {
    await init();
    final when = tz.TZDateTime.now(tz.local).add(after);
    await _plugin.zonedSchedule(
      _idCheckoutAvailable,
      'Check-out sudah bisa',
      '(TES) Anda sudah memenuhi minimal jam kerja. Silakan check-out.',
      when,
      _details(
        channelId: _checkoutChannelId,
        channelName: _checkoutChannelName,
        channelDesc: _checkoutChannelDesc,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Batalkan semua pengingat absensi (check-in, siap check-out, tutup window).
  Future<void> cancelAll() async {
    for (var i = 0; i < _endLeadMinutes.length; i++) {
      await _plugin.cancel(_idWindowEndBase + i);
    }
    await _plugin.cancel(_idCheckoutAvailable);
    await _plugin.cancel(_idCheckIn);
  }
}
