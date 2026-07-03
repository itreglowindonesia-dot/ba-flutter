import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/models/named_ref.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/api_response.dart';
import 'models/product_ref.dart';
import 'models/report_detail.dart';
import 'models/report_group.dart';
import 'models/report_item.dart';
import 'models/report_payload.dart';
import 'reports_api_service.dart';

/// Hasil list laporan beserta metadata pagination.
class ReportsListResult {
  final List<ReportGroup> items;
  final ApiMeta? meta;
  const ReportsListResult(this.items, this.meta);
}

class ReportsRepository {
  ReportsRepository(this._api);

  final ReportsApiService _api;

  // ===================== LIST =====================
  Future<ReportsListResult> list({
    int page = 1,
    String? fromDate,
    String? toDate,
    int? outletId,
  }) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return _mockList(outletId: outletId);
    }
    try {
      final json = await _api.list(
        page: page,
        fromDate: fromDate,
        toDate: toDate,
        outletId: outletId,
      );
      final res = ApiResponse<List<ReportGroup>>.listFromJson(
        json,
        (data) => data
            .whereType<Map<String, dynamic>>()
            .map(ReportGroup.fromJson)
            .toList(),
      );
      return ReportsListResult(res.data ?? const [], res.meta);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // ===================== TOTAL KESELURUHAN =====================
  /// Hitung total keseluruhan laporan BA (tanpa filter tanggal) dengan
  /// menelusuri seluruh halaman `/reports`:
  ///  - `count`   : jumlah transaksi (grup) — dari `meta.total`.
  ///  - `sellOut` : akumulasi `total_price` seluruh grup di semua halaman.
  ///
  /// Dipakai dashboard untuk kartu "Total Laporan Saya" / "Total Sell Out Saya"
  /// tanpa bergantung perhitungan bulan-berjalan di backend.
  Future<({int count, double sellOut})> allTimeTotals() async {
    if (AppConfig.useMockAuth) {
      final m = _mockList();
      final sum = m.items.fold<double>(0, (a, r) => a + r.totalPrice);
      return (count: m.meta?.total ?? m.items.length, sellOut: sum);
    }

    // Halaman pertama: tahu jumlah halaman & jumlah total, mulai menjumlah.
    final first = await list(page: 1);
    var sellOut = first.items.fold<double>(0, (a, r) => a + r.totalPrice);
    final lastPage = first.meta?.lastPage ?? 1;
    final count = first.meta?.total ?? first.items.length;

    // Sisa halaman (bila ada) dijumlahkan.
    for (var page = 2; page <= lastPage; page++) {
      final res = await list(page: page);
      sellOut += res.items.fold<double>(0, (a, r) => a + r.totalPrice);
    }

    return (count: count, sellOut: sellOut);
  }

  // ===================== DETAIL =====================
  Future<ReportDetail> detail(String groupId) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return _mockDetail(groupId);
    }
    try {
      final json = await _api.detail(groupId);
      final data = json['data'] as Map<String, dynamic>?;
      if (data == null) throw const ApiException('Detail laporan tidak ditemukan.');
      return ReportDetail.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // ===================== CREATE / UPDATE / DELETE =====================
  Future<String> create(ReportPayload payload) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      return 'Laporan berhasil dibuat.';
    }
    try {
      final json = await _api.create(payload.toJson());
      return json['message'] as String? ?? 'Laporan berhasil dibuat.';
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<String> update(String groupId, ReportPayload payload) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      return 'Laporan berhasil diperbarui.';
    }
    try {
      final json = await _api.update(groupId, payload.toJson());
      return json['message'] as String? ?? 'Laporan berhasil diperbarui.';
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> delete(String groupId) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return;
    }
    try {
      await _api.delete(groupId);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // ===================== REFERENCE DATA =====================
  Future<NamedRef> distributor() async {
    if (AppConfig.useMockAuth) return _mockDistributor;
    try {
      final data = (await _api.distributor())['data'] as Map<String, dynamic>?;
      return NamedRef.fromJson(data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<NamedRef>> outlets() => _refList(() => _api.outlets(), _mockOutlets);
  Future<List<NamedRef>> provinces() =>
      _refList(() => _api.provinces(), _mockProvinces);
  Future<List<NamedRef>> brands() => _refList(() => _api.brands(), _mockBrands);

  Future<List<NamedRef>> cities(int provinceId) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return _mockCities[provinceId] ?? const [];
    }
    try {
      return _parseRefList(await _api.cities(provinceId));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<ProductRef>> products(int brandId) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return _mockProducts[brandId] ?? const [];
    }
    try {
      final json = await _api.products(brandId);
      final data = json['data'];
      return data is List
          ? data
              .whereType<Map<String, dynamic>>()
              .map(ProductRef.fromJson)
              .toList()
          : const [];
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<NamedRef>> _refList(
    Future<Map<String, dynamic>> Function() call,
    List<NamedRef> mock,
  ) async {
    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return mock;
    }
    try {
      return _parseRefList(await call());
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  List<NamedRef> _parseRefList(Map<String, dynamic> json) {
    final data = json['data'];
    return data is List
        ? data.whereType<Map<String, dynamic>>().map(NamedRef.fromJson).toList()
        : const [];
  }

  // ===================== MOCK DATA =====================
  static const _mockDistributor =
      NamedRef(id: 3, name: 'PT Distributor Sejahtera');

  static const _mockOutlets = [
    NamedRef(id: 1, name: 'Toko Maju Jaya'),
    NamedRef(id: 2, name: 'Indomaret Sudirman'),
    NamedRef(id: 3, name: 'Toko Berkah'),
  ];

  static const _mockProvinces = [
    NamedRef(id: 11, name: 'DKI Jakarta'),
    NamedRef(id: 12, name: 'Jawa Barat'),
  ];

  static const _mockCities = {
    11: [
      NamedRef(id: 101, name: 'Jakarta Pusat'),
      NamedRef(id: 102, name: 'Jakarta Selatan'),
    ],
    12: [
      NamedRef(id: 201, name: 'Bandung'),
      NamedRef(id: 202, name: 'Bekasi'),
    ],
  };

  static const _mockBrands = [
    NamedRef(id: 1, name: 'Wardah'),
    NamedRef(id: 2, name: 'Make Over'),
  ];

  static const _mockProducts = {
    1: [
      ProductRef(id: 9, name: 'Wardah Lightening Serum', het: 75000),
      ProductRef(id: 10, name: 'Wardah Lip Cream', het: 55000),
    ],
    2: [
      ProductRef(id: 21, name: 'Make Over Powder Foundation', het: 180000),
      ProductRef(id: 22, name: 'Make Over Lip Matte', het: 120000),
    ],
  };

  ReportsListResult _mockList({int? outletId}) {
    final all = [
      ReportGroup(
        groupId: 'TRX-20260629-001',
        date: DateTime(2026, 6, 29),
        accountType: 'GT',
        channel: 'Direct',
        distributor: _mockDistributor,
        outlet: _mockOutlets[0],
        totalItems: 3,
        totalPrice: 450000,
      ),
      ReportGroup(
        groupId: 'TRX-20260628-004',
        date: DateTime(2026, 6, 28),
        accountType: 'MT',
        channel: 'Indirect',
        distributor: _mockDistributor,
        outlet: _mockOutlets[1],
        totalItems: 5,
        totalPrice: 1280000,
      ),
      ReportGroup(
        groupId: 'TRX-20260627-002',
        date: DateTime(2026, 6, 27),
        accountType: 'GT',
        channel: 'Direct',
        distributor: _mockDistributor,
        outlet: _mockOutlets[2],
        totalItems: 2,
        totalPrice: 320000,
      ),
    ];
    final filtered = outletId == null
        ? all
        : all.where((r) => r.outlet?.id == outletId).toList();
    return ReportsListResult(
      filtered,
      const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 3),
    );
  }

  ReportDetail _mockDetail(String groupId) {
    return ReportDetail(
      groupId: groupId,
      date: DateTime(2026, 6, 29),
      accountType: 'GT',
      channel: 'Direct',
      distributor: _mockDistributor,
      province: _mockProvinces[0],
      city: _mockCities[11]!.first,
      outlet: _mockOutlets[0],
      totalPrice: 450000,
      items: const [
        ReportItem(
          id: 50,
          brand: NamedRef(id: 1, name: 'Wardah'),
          product: NamedRef(id: 9, name: 'Wardah Lightening Serum'),
          quantity: 3,
          het: 75000,
          unitPrice: 70000,
          discount: 0,
          totalPrice: 210000,
          marginType: 'percent',
          marginFormatted: '6,7%',
          marginAmountFormatted: 'Rp 5.000',
        ),
        ReportItem(
          id: 51,
          brand: NamedRef(id: 2, name: 'Make Over'),
          product: NamedRef(id: 22, name: 'Make Over Lip Matte'),
          quantity: 2,
          het: 120000,
          unitPrice: 120000,
          discount: 0,
          totalPrice: 240000,
          marginType: 'percent',
          marginFormatted: '0%',
          marginAmountFormatted: 'Rp 0',
        ),
      ],
    );
  }
}
