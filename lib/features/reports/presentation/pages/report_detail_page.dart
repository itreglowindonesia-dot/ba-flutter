import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../data/models/report_detail.dart';
import '../../data/models/report_item.dart';
import '../../data/reports_repository.dart';
import '../bloc/report_detail_bloc.dart';
import 'report_form_page.dart';

class ReportDetailPage extends StatelessWidget {
  const ReportDetailPage({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ReportDetailBloc(context.read<ReportsRepository>())
        ..add(ReportDetailRequested(groupId)),
      child: _DetailView(groupId: groupId),
    );
  }
}

class _DetailView extends StatelessWidget {
  const _DetailView({required this.groupId});

  final String groupId;

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan'),
        content: const Text('Yakin ingin menghapus transaksi ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<ReportDetailBloc>().add(ReportDetailDeleted(groupId));
    }
  }

  Future<void> _edit(BuildContext context) async {
    final bloc = context.read<ReportDetailBloc>();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ReportFormPage(groupId: groupId)),
    );
    if (changed == true) bloc.add(ReportDetailRequested(groupId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReportDetailBloc, ReportDetailState>(
      listenWhen: (p, c) =>
          p.deleted != c.deleted ||
          (p.errorMessage != c.errorMessage && c.errorMessage != null),
      listener: (context, state) {
        if (state.deleted) {
          AppSnackbar.success(context, 'Laporan berhasil dihapus.');
          Navigator.of(context).pop(true);
        } else if (state.errorMessage != null && !state.deleting) {
          AppSnackbar.error(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        final detail = state.detail;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Laporan'),
            actions: [
              if (detail != null) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(context),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: state.deleting ? null : () => _confirmDelete(context),
                ),
              ],
            ],
          ),
          body: switch (state.status) {
            ReportDetailStatus.loading || ReportDetailStatus.initial =>
              const Center(child: CircularProgressIndicator()),
            ReportDetailStatus.failure => EmptyState.error(
                message: state.errorMessage,
                onRetry: () => context
                    .read<ReportDetailBloc>()
                    .add(ReportDetailRequested(groupId)),
              ),
            ReportDetailStatus.success => _DetailContent(detail: detail!),
          },
        );
      },
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.detail});

  final ReportDetail detail;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header transaksi.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(detail.groupId,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _row(context, 'Tanggal', Formatters.dateFull(detail.date)),
                _row(context, 'Distributor', detail.distributor?.name ?? '-'),
                _row(context, 'Outlet', detail.outlet?.name ?? '-'),
                _row(context, 'Provinsi / Kota',
                    '${detail.province?.name ?? '-'} / ${detail.city?.name ?? '-'}'),
                _row(context, 'Tipe Akun', detail.accountType),
                _row(context, 'Channel', detail.channel),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Item (${detail.totalItems})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...detail.items.map((item) => _ItemCard(item: item)),
        const SizedBox(height: 8),
        // Grand total.
        Card(
          color: Theme.of(context).colorScheme.primary,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total Keseluruhan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        )),
                Text(
                  Formatters.rupiah(detail.totalPrice),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: TextStyle(color: scheme.outline)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});

  final ReportItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Selisih harga jual vs HET → diskon (negatif) atau markup (positif).
    final diff = item.unitPrice - item.het;
    final hasHet = item.het > 0;
    final isDiscount = diff < 0;
    final deltaColor = isDiscount ? AppColors.danger : AppColors.success;
    final percent = hasHet ? (diff / item.het * 100) : 0;
    final percentStr = item.marginFormatted ??
        '${percent >= 0 ? '+' : ''}${percent.toStringAsFixed(1)}%';
    final amountStr =
        '${diff < 0 ? '-' : '+'}${Formatters.rupiah(diff.abs())}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: brand + produk + badge qty.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item.brand?.name ?? '-').toUpperCase(),
                        style: TextStyle(
                          color: scheme.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.product?.name ?? '-',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${item.quantity} Pcs',
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 22, color: scheme.outlineVariant.withValues(alpha: 0.6)),
            // Harga jual & subtotal.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _LabeledValue(
                    label: 'HARGA JUAL',
                    value: Formatters.rupiah(item.unitPrice),
                  ),
                ),
                _LabeledValue(
                  label: 'SUBTOTAL',
                  value: Formatters.rupiah(item.totalPrice),
                  alignEnd: true,
                  valueColor: scheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Diskon/markup + HET.
            Row(
              children: [
                if (hasHet && diff != 0) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: deltaColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${isDiscount ? 'Diskon' : 'Markup'}: $percentStr',
                      style: TextStyle(
                        color: deltaColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    amountStr,
                    style: TextStyle(
                      color: deltaColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  'HET: ${Formatters.rupiah(item.het)}',
                  style: TextStyle(color: scheme.outline, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pasangan label kecil + nilai (untuk Harga Jual / Subtotal).
class _LabeledValue extends StatelessWidget {
  const _LabeledValue({
    required this.label,
    required this.value,
    this.alignEnd = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool alignEnd;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: scheme.outline,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
