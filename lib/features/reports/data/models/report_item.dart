import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/num_parse.dart';

/// Satu baris item pada detail laporan.
class ReportItem {
  final int id;
  final NamedRef? brand;
  final NamedRef? product;
  final int quantity;
  final double het;
  final double unitPrice;
  final double discount;
  final double totalPrice;
  final String? marginType;
  final String? marginFormatted;
  final String? marginAmountFormatted;

  const ReportItem({
    this.id = 0,
    this.brand,
    this.product,
    this.quantity = 0,
    this.het = 0,
    this.unitPrice = 0,
    this.discount = 0,
    this.totalPrice = 0,
    this.marginType,
    this.marginFormatted,
    this.marginAmountFormatted,
  });

  factory ReportItem.fromJson(Map<String, dynamic> json) => ReportItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        brand: NamedRef.fromJsonOrNull(json['brand']),
        product: NamedRef.fromJsonOrNull(json['product']),
        quantity: asInt(json['quantity']),
        het: asDouble(json['het']),
        unitPrice: asDouble(json['unit_price']),
        discount: asDouble(json['discount']),
        totalPrice: asDouble(json['total_price']),
        marginType: json['margin_type'] as String?,
        marginFormatted: json['margin_formatted'] as String?,
        marginAmountFormatted: json['margin_amount_formatted'] as String?,
      );
}
