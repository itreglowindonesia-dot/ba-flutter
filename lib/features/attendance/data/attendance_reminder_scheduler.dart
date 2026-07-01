import '../../../core/notifications/checkout_reminder_service.dart';
import 'attendance_repository.dart';
import 'models/attendance_status.dart';

/// Menyelaraskan pengingat absensi lokal dengan status absensi hari ini.
///
/// Dipakai bersama oleh [AttendanceBloc] (menyinkronkan dari status yang baru
/// di-fetch) dan saat login/startup ([refresh]) agar pengingat check-in tetap
/// terjadwal walau user belum membuka tab Absensi.
class AttendanceReminderScheduler {
  AttendanceReminderScheduler(this._repository, this._reminder);

  final AttendanceRepository _repository;
  final CheckoutReminderService _reminder;

  /// Ambil status terbaru lalu sinkronkan pengingat. Aman dipanggil di latar;
  /// kegagalan (mis. offline) diabaikan diam-diam.
  Future<void> refresh() async {
    try {
      final data = await _repository.getStatus();
      await sync(data);
    } catch (_) {
      // Abaikan — penjadwalan pengingat tidak boleh mengganggu alur lain.
    }
  }

  /// Selaraskan pengingat dari [data] yang sudah ada: selalu batalkan jadwal
  /// lama dulu, lalu jadwalkan yang relevan dengan status saat ini.
  Future<void> sync(AttendanceStatus data) async {
    await _reminder.cancelAll();

    // Hari libur / bukan hari kerja → tanpa pengingat.
    if (!data.isWorkingDay || data.isDayOff) return;

    if (data.isCheckIn) {
      // Belum check-in → ingatkan 8 menit sebelum window absensi dibuka.
      if (data.window.start != '-') {
        await _reminder.scheduleCheckInReminder(data.window.start);
      }
    } else {
      // Sudah check-in → notifikasi saat check-out tersedia + menjelang tutup.
      final target = _checkoutAvailableTarget(data);
      if (target != null) {
        await _reminder.scheduleCheckoutAvailable(target);
      }
      if (data.window.end != '-') {
        await _reminder.scheduleBeforeWindowEnd(data.window.end);
      }
    }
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
