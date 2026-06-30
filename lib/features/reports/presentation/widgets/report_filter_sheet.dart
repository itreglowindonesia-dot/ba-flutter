import 'package:flutter/material.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/primary_button.dart';

/// Hasil dari filter sheet.
class ReportFilterResult {
  final DateTime? from;
  final DateTime? to;
  final NamedRef? outlet;
  final bool clear;

  const ReportFilterResult({this.from, this.to, this.outlet, this.clear = false});
}

/// Bottom sheet untuk memfilter laporan berdasar rentang tanggal & outlet.
class ReportFilterSheet extends StatefulWidget {
  const ReportFilterSheet({
    super.key,
    required this.outlets,
    this.initialFrom,
    this.initialTo,
    this.initialOutlet,
  });

  final List<NamedRef> outlets;
  final DateTime? initialFrom;
  final DateTime? initialTo;
  final NamedRef? initialOutlet;

  @override
  State<ReportFilterSheet> createState() => _ReportFilterSheetState();
}

class _ReportFilterSheetState extends State<ReportFilterSheet> {
  DateTime? _from;
  DateTime? _to;
  NamedRef? _outlet;

  @override
  void initState() {
    super.initState();
    _from = widget.initialFrom;
    _to = widget.initialTo;
    _outlet = widget.initialOutlet;
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime(2026, 6, 29);
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _from : _to) ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => isFrom ? _from = picked : _to = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filter Laporan',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _DateField(
                  label: 'Dari Tanggal',
                  value: _from,
                  onTap: () => _pickDate(isFrom: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateField(
                  label: 'Sampai Tanggal',
                  value: _to,
                  onTap: () => _pickDate(isFrom: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<NamedRef>(
            initialValue: _outlet,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Outlet',
              prefixIcon: Icon(Icons.storefront_outlined),
              hintText: 'Semua outlet',
            ),
            items: widget.outlets
                .map((o) => DropdownMenuItem(value: o, child: Text(o.name)))
                .toList(),
            onChanged: (v) => setState(() => _outlet = v),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(
                    const ReportFilterResult(clear: true),
                  ),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Terapkan',
                  expanded: false,
                  onPressed: () => Navigator.of(context).pop(
                    ReportFilterResult(from: _from, to: _to, outlet: _outlet),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onTap});

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(value == null ? '-' : Formatters.dateMedium(value)),
      ),
    );
  }
}
