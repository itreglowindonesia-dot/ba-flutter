import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/num_parse.dart';
import 'report_item.dart';

/// Detail satu transaksi laporan (`GET /reports/{group_id}`).
class ReportDetail {
  final String groupId;
  final DateTime? date;
  final String accountType;
  final String channel;
  final NamedRef? distributor;
  final NamedRef? province;
  final NamedRef? city;
  final NamedRef? outlet;
  final List<ReportItem> items;
  final double totalPrice;

  const ReportDetail({
    required this.groupId,
    this.date,
    this.accountType = '',
    this.channel = '',
    this.distributor,
    this.province,
    this.city,
    this.outlet,
    this.items = const [],
    this.totalPrice = 0,
  });

  int get totalItems => items.length;

  factory ReportDetail.fromJson(Map<String, dynamic> json) {
    final items = json['items'];
    return ReportDetail(
      groupId: json['group_id'] as String? ?? '-',
      date: DateTime.tryParse(json['date'] as String? ?? ''),
      accountType: json['account_type'] as String? ?? '',
      channel: json['channel'] as String? ?? '',
      distributor: NamedRef.fromJsonOrNull(json['distributor']),
      province: NamedRef.fromJsonOrNull(json['province']),
      city: NamedRef.fromJsonOrNull(json['city']),
      outlet: NamedRef.fromJsonOrNull(json['outlet']),
      items: items is List
          ? items
              .whereType<Map<String, dynamic>>()
              .map(ReportItem.fromJson)
              .toList()
          : const [],
      totalPrice: asDouble(json['total_price']),
    );
  }
}
