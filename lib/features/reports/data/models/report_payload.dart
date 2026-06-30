/// Satu baris item saat membuat/menyunting laporan.
class ReportItemInput {
  final int brandId;
  final int productId;
  final int quantity;

  /// Harga satuan dikirim apa adanya sebagai string (server membersihkan titik).
  final String unitPrice;

  const ReportItemInput({
    required this.brandId,
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });

  Map<String, dynamic> toJson() => {
        'brand_id': brandId,
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
      };
}

/// Body untuk `POST /reports` & `PUT /reports/{group_id}`.
class ReportPayload {
  final String date;
  final int distributorId;
  final String accountType;
  final String channel;
  final int provinceId;
  final int cityId;
  final int outletId;
  final List<ReportItemInput> items;

  const ReportPayload({
    required this.date,
    required this.distributorId,
    required this.accountType,
    required this.channel,
    required this.provinceId,
    required this.cityId,
    required this.outletId,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'distributor_id': distributorId,
        'account_type': accountType,
        'channel': channel,
        'province_id': provinceId,
        'city_id': cityId,
        'outlet_id': outletId,
        'items': items.map((e) => e.toJson()).toList(),
      };
}
