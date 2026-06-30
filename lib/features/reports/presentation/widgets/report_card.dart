import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/report_group.dart';

/// Kartu ringkasan satu transaksi pada list laporan.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, this.onTap});

  final ReportGroup report;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  report.outlet?.name ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              if (report.accountType.isNotEmpty)
                StatusBadge(label: report.accountType, tone: BadgeTone.info),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            report.distributor?.name ?? '-',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.outline),
          ),
          const Divider(height: 20),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 15, color: scheme.outline),
              const SizedBox(width: 6),
              Text(Formatters.dateMedium(report.date),
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 16),
              Icon(Icons.inventory_2_outlined, size: 15, color: scheme.outline),
              const SizedBox(width: 6),
              Text('${report.totalItems} item',
                  style: Theme.of(context).textTheme.bodySmall),
              const Spacer(),
              Text(
                Formatters.rupiah(report.totalPrice),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
