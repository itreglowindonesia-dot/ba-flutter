import 'package:flutter/foundation.dart';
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
  static const _idCheckIn = 9120; // pengingat menjelang window buka
  static const _idCheckInAvailable = 9121; // saat window sudah buka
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
    final notif = await android?.requestNotificationsPermission();
    final exact = await android?.requestExactAlarmsPermission();
    final enabled = await android?.areNotificationsEnabled();
    debugPrint(
      '[Notif] requestPermissions: notif=$notif exact=$exact enabled=$enabled',
    );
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

  /// Jadwalkan pengingat check-in **harian** [leadMinutes] menit sebelum window
  /// buka ([startHHmm], mis. "08:00"). Berulang tiap hari pada jam yang sama
  /// (`DateTimeComponents.time`) sehingga tetap berbunyi walau app tak dibuka.
  /// Bila jam hari ini sudah lewat, jadwal pertama mulai besok.
  ///
  /// Day-off tidak diketahui di masa depan (berbasis pengajuan), jadi pengingat
  /// ini dibatalkan lewat [cancelCheckInReminder] saat sync mendeteksi hari ini
  /// day-off, lalu dibuat ulang saat sync di hari kerja berikutnya.
  Future<void> scheduleCheckInReminder(
    String startHHmm, {
    int leadMinutes = _checkInLeadMinutes,
  }) async {
    await init();
    final start = _todayAt(startHHmm);
    if (start == null) return;

    var when = start.subtract(Duration(minutes: leadMinutes));
    final now = tz.TZDateTime.now(tz.local);
    // Pengingat harian: bila jam hari ini sudah lewat, mulai dari besok.
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }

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
      // Ulangi tiap hari pada jam yang sama.
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Jadwalkan notifikasi "waktunya check-in" tepat saat window buka pada
  /// [target] (waktu wall-clock WIB). Dilewati bila waktunya sudah lewat —
  /// gunakan [showCheckInAvailableNow] sebagai fallback untuk kasus itu.
  Future<void> scheduleCheckInAvailable(DateTime target) async {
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
      _idCheckInAvailable,
      'Waktunya check-in',
      'Absensi sudah dibuka. Silakan lakukan check-in.',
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

  /// Tampilkan **segera** notifikasi "waktunya check-in" (bukan terjadwal).
  /// Fallback saat app dibuka dan window check-in sudah buka tapi user belum
  /// check-in, mis. bila notifikasi terjadwal gagal terkirim.
  Future<void> showCheckInAvailableNow() async {
    await init();
    debugPrint('[Notif] showCheckInAvailableNow()');
    await _plugin.show(
      _idCheckInAvailable,
      'Waktunya check-in',
      'Absensi sudah dibuka. Silakan lakukan check-in.',
      _details(
        channelId: _checkinChannelId,
        channelName: _checkinChannelName,
        channelDesc: _checkinChannelDesc,
      ),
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

  /// Tampilkan **segera** notifikasi "check-out sudah bisa" (bukan terjadwal).
  /// Dipakai sebagai fallback saat app dibuka dan jam check-out sudah lewat,
  /// mis. bila notifikasi terjadwal gagal terkirim (dibunuh sistem/baterai).
  Future<void> showCheckoutAvailableNow() async {
    await init();
    debugPrint('[Notif] showCheckoutAvailableNow()');
    await _plugin.show(
      _idCheckoutAvailable,
      'Check-out sudah bisa',
      'Anda sudah memenuhi minimal jam kerja. Silakan lakukan check-out.',
      _details(
        channelId: _checkoutChannelId,
        channelName: _checkoutChannelName,
        channelDesc: _checkoutChannelDesc,
      ),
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

  /// Batalkan pengingat check-in harian + "waktunya check-in"
  /// (mis. saat hari ini day-off).
  Future<void> cancelCheckInReminder() async {
    await _plugin.cancel(_idCheckIn);
    await _plugin.cancel(_idCheckInAvailable);
  }

  /// Batalkan hanya notifikasi "waktunya check-in" (mis. setelah user check-in).
  Future<void> cancelCheckInAvailable() async {
    await _plugin.cancel(_idCheckInAvailable);
  }

  /// Batalkan pengingat seputar check-out (siap check-out + menjelang tutup).
  Future<void> cancelCheckoutReminders() async {
    for (var i = 0; i < _endLeadMinutes.length; i++) {
      await _plugin.cancel(_idWindowEndBase + i);
    }
    await _plugin.cancel(_idCheckoutAvailable);
  }

  /// Batalkan semua pengingat absensi (check-in, siap check-out, tutup window).
  Future<void> cancelAll() async {
    await cancelCheckoutReminders();
    await cancelCheckInReminder();
  }
}
