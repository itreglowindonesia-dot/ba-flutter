import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/models/named_ref.dart';
import '../../../core/network/api_exception.dart';
import '../../reports/data/reports_repository.dart';
import 'dashboard_api_service.dart';
import 'models/dashboard_summary.dart';

class DashboardRepository {
  DashboardRepository(this._api, this._reports);

  final DashboardApiService _api;
  final ReportsRepository _reports;

  Future<DashboardSummary> getSummary() async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      return _mockSummary();
    }
    try {
      // Ambil dashboard + distributor + outlets + total laporan paralel.
      // `allTimeTotals` menghitung total keseluruhan dari /reports (client-side)
      // agar tidak bergantung perhitungan bulan-berjalan di backend.
      final results = await Future.wait([
        _api.getDashboard(),
        _api.meDistributor(),
        _api.meOutlets(),
      ]);
      final totalsFuture = _reports.allTimeTotals();

      final data = (results[0]['data']) as Map<String, dynamic>?;
      if (data == null) {
        throw const ApiException('Gagal memuat data dashboard.');
      }
      final distData = results[1]['data'];
      final outletsData = results[2]['data'];

      final base = DashboardSummary.fromJson(data);

      // Timpa dua kartu dengan hasil hitung client-side. Jika gagal (mis. error
      // jaringan saat menelusuri halaman), pertahankan nilai dari server.
      int? reportsCount;
      double? sellOut;
      try {
        final totals = await totalsFuture;
        reportsCount = totals.count;
        sellOut = totals.sellOut;
      } catch (_) {
        // biarkan pakai nilai bawaan dari /dashboard
      }

      return base.copyWith(
        distributor: distData is Map<String, dynamic>
            ? NamedRef.fromJson(distData)
            : null,
        outlets: outletsData is List
            ? outletsData
                .whereType<Map<String, dynamic>>()
                .map(NamedRef.fromJson)
                .toList()
            : const [],
        totalReportsMonth: reportsCount,
        totalSellOutMonth: sellOut,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // --- Data dummy untuk mode demo ---
  DashboardSummary _mockSummary() {
    DateTime day(int offset) => DateTime(2026, 6, 29 - offset);

    final recent = [
      RecentReport(
        groupId: 'TRX-20260629-001',
        date: day(0),
        outletName: 'Toko Maju Jaya',
        totalPrice: 450000,
      ),
      RecentReport(
        groupId: 'TRX-20260628-004',
        date: day(1),
        outletName: 'Indomaret Sudirman',
        totalPrice: 1280000,
      ),
      RecentReport(
        groupId: 'TRX-20260627-002',
        date: day(2),
        outletName: 'Toko Berkah',
        totalPrice: 320000,
      ),
      RecentReport(
        groupId: 'TRX-20260626-007',
        date: day(3),
        outletName: 'Alfamart Thamrin',
        totalPrice: 875000,
      ),
      RecentReport(
        groupId: 'TRX-20260625-003',
        date: day(4),
        outletName: 'Toko Sentosa',
        totalPrice: 1540000,
      ),
    ];

    return DashboardSummary(
      rbsName: 'Andi Wijaya',
      kamName: 'Rina Pratiwi',
      totalReportsMonth: 18,
      totalSellOutMonth: 12750000,
      attendanceToday: const AttendanceToday(checkedIn: true, checkedOut: false),
      alerts: AttendanceAlerts(
        incompleteAttendance:
            IncompleteAttendance(date: day(1), time: '07:45:00'),
        missingAttendanceYesterday: true,
      ),
      recentReports: recent,
      distributor: const NamedRef(id: 1, name: 'CV TUNAS JAYA PERSADA'),
      outlets: const [
        NamedRef(id: 1, name: 'Guardian TSM'),
        NamedRef(id: 2, name: 'Watson Senayan City'),
      ],
    );
  }
}
