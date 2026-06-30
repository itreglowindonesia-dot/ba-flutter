import 'package:intl/intl.dart';

import '../config/app_constants.dart';

/// Helper format mata uang & tanggal dengan locale Indonesia.
class Formatters {
  Formatters._();

  static final NumberFormat _rupiah = NumberFormat.currency(
    locale: AppConstants.localeId,
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _thousands =
      NumberFormat.decimalPattern(AppConstants.localeId);

  /// `450000` -> `Rp 450.000`.
  static String rupiah(num? value) => _rupiah.format(value ?? 0);

  /// `50000` -> `50.000` (tanpa simbol; untuk input harga).
  static String thousands(num? value) => _thousands.format(value ?? 0);

  /// Buang pemisah ribuan menjadi angka mentah (`"50.000"` -> `50000`).
  static String stripThousands(String input) =>
      input.replaceAll(RegExp(r'[^0-9]'), '');

  /// `2026-06-29` -> `29 Jun 2026`.
  static String dateMedium(DateTime? date) =>
      date == null ? '-' : DateFormat('dd MMM yyyy', AppConstants.localeId).format(date);

  /// `2026-06-29` -> `Senin, 29 Juni 2026`.
  static String dateFull(DateTime? date) =>
      date == null ? '-' : DateFormat('EEEE, dd MMMM yyyy', AppConstants.localeId).format(date);

  /// Format tanggal untuk dikirim ke API (`yyyy-MM-dd`).
  static String apiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  /// `08:00:00` / DateTime -> `08:00`.
  static String time(DateTime? date) =>
      date == null ? '-' : DateFormat('HH:mm', AppConstants.localeId).format(date);

  /// Parse aman string tanggal API (`null` bila gagal).
  static DateTime? tryParseDate(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  /// Waktu relatif berbahasa Indonesia (mis. "2 jam lalu", "Kemarin").
  static String relativeTime(DateTime? date) {
    if (date == null) return '-';
    final diff = DateTime.now().difference(date);
    if (diff.isNegative) return 'Baru saja';
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return dateMedium(date);
  }
}
