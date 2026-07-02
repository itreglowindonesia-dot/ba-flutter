import 'package:flutter/foundation.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/notifications/checkout_reminder_service.dart';
import '../../../core/storage/daily_notify_store.dart';
import 'attendance_repository.dart';
import 'models/attendance_status.dart';

/// Menyelaraskan pengingat absensi lokal dengan status absensi hari ini.
///
/// Dipakai bersama oleh [AttendanceBloc] (menyinkronkan dari status yang baru
/// di-fetch) dan saat login/startup ([refresh]) agar pengingat check-in tetap
/// terjadwal walau user belum membuka tab Absensi.
class AttendanceReminderScheduler {
  AttendanceReminderScheduler(this._repository, this._reminder, this._notified);

  final AttendanceRepository _repository;
  final CheckoutReminderService _reminder;
  final DailyNotifyStore _notified;

  /// Ambil status terbaru lalu sinkronkan pengingat. Aman dipanggil di latar;
  /// kegagalan (mis. offline) diabaikan diam-diam.
  Future<void> refresh() async {
    try {
      final data = await _repository.getStatus();
      await sync(data);
    } catch (e, s) {
      // Abaikan — penjadwalan pengingat tidak boleh mengganggu alur lain.
      debugPrint('[Notif] refresh error: $e\n$s');
    }
  }

  /// Selaraskan pengingat dari [data] yang sudah ada dengan status saat ini.
  ///
  /// Pengingat check-in bersifat **harian berulang**: tetap dijadwalkan di hari
  /// kerja (bahkan setelah user sudah check-in, agar besok tetap berbunyi) dan
  /// hanya dibatalkan saat hari ini day-off — lalu dibuat ulang saat sync
  /// berikutnya di hari kerja. Pengingat check-out bersifat sekali per hari dan
  /// hanya relevan setelah user check-in.
  Future<void> sync(AttendanceStatus data) async {
    debugPrint(
      '[Notif] sync: workingDay=${data.isWorkingDay} dayOff=${data.isDayOff} '
      'nextType=${data.nextType} isCheckIn=${data.isCheckIn} '
      'window=${data.window.start}..${data.window.end} now=${DateTime.now()}',
    );
    // Hari libur / bukan hari kerja → batalkan semua pengingat.
    if (!data.isWorkingDay || data.isDayOff) {
      debugPrint('[Notif] sync: day-off/non-working → cancelAll');
      await _reminder.cancelAll();
      return;
    }

    // Pengingat check-in harian (menjelang window buka) — selalu aktif di hari
    // kerja, termasuk setelah user check-in agar besok tetap berbunyi.
    if (data.window.start != '-') {
      await _reminder.scheduleCheckInReminder(data.window.start);
    } else {
      await _reminder.cancelCheckInReminder();
    }

    if (data.isCheckIn) {
      // Belum check-in → tidak ada pengingat check-out yang relevan.
      await _reminder.cancelCheckoutReminders();

      // Notifikasi "waktunya check-in" saat window buka.
      final open = _todayAt(data.window.start);
      if (open != null) {
        final now = DateTime.now();
        if (open.isAfter(now)) {
          // Window belum buka → jadwalkan tepat saat buka.
          debugPrint('[Notif] checkIn: window belum buka → schedule @ $open');
          await _reminder.scheduleCheckInAvailable(open);
        } else {
          final already = await _notified.isNotified(
            AppConstants.checkInNotifiedDateKey,
            now,
          );
          debugPrint(
            '[Notif] checkIn: window sudah buka (open=$open) '
            'alreadyNotifiedToday=$already',
          );
          if (!already) {
            // Window sudah buka & belum check-in → tampil sekarang, sekali/hari.
            await _reminder.showCheckInAvailableNow();
            await _notified.markNotified(
              AppConstants.checkInNotifiedDateKey,
              now,
            );
          }
        }
      } else {
        debugPrint('[Notif] checkIn: window.start invalid=${data.window.start}');
      }
    } else {
      // Sudah check-in → matikan notifikasi "waktunya check-in".
      await _reminder.cancelCheckInAvailable();

      // Notifikasi saat check-out tersedia + menjelang tutup.
      final target = _checkoutAvailableTarget(data);
      if (target != null) {
        final now = DateTime.now();
        if (target.isAfter(now)) {
          // Masih di masa depan → jadwalkan notifikasi tepat saat tersedia.
          await _reminder.scheduleCheckoutAvailable(target);
        } else if (!await _notified.isNotified(
          AppConstants.checkoutNotifiedDateKey,
          now,
        )) {
          // Sudah tersedia (jam sudah lewat) → tampilkan pengingat sekarang,
          // sekali per hari (fallback bila notifikasi terjadwal tak terkirim).
          await _reminder.showCheckoutAvailableNow();
          await _notified.markNotified(
            AppConstants.checkoutNotifiedDateKey,
            now,
          );
        }
      }
      if (data.window.end != '-') {
        await _reminder.scheduleBeforeWindowEnd(data.window.end);
      }
    }
  }

  /// Bangun waktu hari ini pukul [hhmm] (`HH:MM`) di zona lokal. Null bila
  /// format tidak valid atau [hhmm] adalah placeholder '-'.
  DateTime? _todayAt(String hhmm) {
    if (hhmm == '-') return null;
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, h, m);
  }

  /// Waktu saat check-out mulai diizinkan: utamakan jam server
  /// (`checkout_available_at`), fallback ke jam check-in + minimal jam kerja.
  DateTime? _checkoutAvailableTarget(AttendanceStatus data) {
    final at = data.checkoutAvailableAt;
    if (at != null) {
      final parts = at.split(':');
      if (parts.length >= 2) {
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h != null && m != null) {
          final now = DateTime.now();
          return DateTime(now.year, now.month, now.day, h, m);
        }
      }
    }
    final checkIn = data.checkInAt;
    if (checkIn != null) {
      return checkIn.add(Duration(hours: data.minimumWorkHours));
    }
    return null;
  }
}
