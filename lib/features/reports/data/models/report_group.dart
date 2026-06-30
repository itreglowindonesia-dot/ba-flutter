import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/num_parse.dart';

/// Ringkasan satu transaksi laporan (item list `GET /reports`).
class ReportGroup {
  final String groupId;
  final DateTime? date;
  final String accountType;
  final String channel;
  final NamedRef? distributor;
  final NamedRef? outlet;
  final int totalItems;
  final double totalPrice;

  const ReportGroup({
    required this.groupId,
    this.date,
    this.accountType = '',
    this.channel = '',
    this.distributor,
    this.outlet,
    this.totalItems = 0,
    this.totalPrice = 0,
  });

  factory ReportGroup.fromJson(Map<String, dynamic> json) => ReportGroup(
        groupId: json['group_id'] as String? ?? '-',
        date: DateTime.tryParse(json['date'] as String? ?? ''),
        accountType: json['account_type'] as String? ?? '',
        channel: json['channel'] as String? ?? '',
        distributor: NamedRef.fromJsonOrNull(json['distributor']),
        outlet: NamedRef.fromJsonOrNull(json['outlet']),
        totalItems: asInt(json['total_items']),
        totalPrice: asDouble(json['total_price']),
      );
}
