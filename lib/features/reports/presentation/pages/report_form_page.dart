import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/thousands_input_formatter.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/models/product_ref.dart';
import '../../data/models/report_payload.dart';
import '../../data/reports_repository.dart';
import '../bloc/report_form_bloc.dart';

/// Satu baris item dalam form (state lokal + controller).
class _ItemRow {
  NamedRef? brand;
  ProductRef? product;
  final TextEditingController qty = TextEditingController();
  final TextEditingController price = TextEditingController();

  double get subtotal {
    final q = int.tryParse(qty.text.trim()) ?? 0;
    final p = int.tryParse(Formatters.stripThousands(price.text)) ?? 0;
    return (q * p).toDouble();
  }

  void dispose() {
    qty.dispose();
    price.dispose();
  }
}

class ReportFormPage extends StatelessWidget {
  const ReportFormPage({super.key, this.groupId});

  final String? groupId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ReportFormBloc(context.read<ReportsRepository>())
        ..add(const ReportFormStarted()),
      child: _FormView(groupId: groupId),
    );
  }
}

class _FormView extends StatefulWidget {
  const _FormView({this.groupId});

  final String? groupId;

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  final _formKey = GlobalKey<FormState>();

  // Batas markup persen agar muat di kolom `discount` server (DECIMAL(5,2)).
  static const double _maxMarkupPercent = 999.99;

  DateTime _date = DateTime(2026, 6, 29);
  String? _accountType;
  String? _channel;
  NamedRef? _province;
  NamedRef? _city;
  NamedRef? _outlet;
  final List<_ItemRow> _items = [_ItemRow()];

  bool get _isEdit => widget.groupId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _loadForEdit();
  }

  Future<void> _loadForEdit() async {
    try {
      final detail =
          await context.read<ReportsRepository>().detail(widget.groupId!);
      if (!mounted) return;
      setState(() {
        _date = detail.date ?? _date;
        _accountType = detail.accountType.isEmpty ? null : detail.accountType;
        _channel = detail.channel.isEmpty ? null : detail.channel;
        _province = detail.province;
        _city = detail.city;
        _outlet = detail.outlet;
        for (final r in _items) {
          r.dispose();
        }
        _items
          ..clear()
          ..addAll(detail.items.map((it) {
            final row = _ItemRow()
              ..brand = it.brand
              ..product = it.product == null
                  ? null
                  : ProductRef(
                      id: it.product!.id, name: it.product!.name, het: it.het);
            row.qty.text = '${it.quantity}';
            row.price.text = Formatters.thousands(it.unitPrice);
            return row;
          }));
        if (_items.isEmpty) _items.add(_ItemRow());
      });
      // Picu cascading load.
      final bloc = context.read<ReportFormBloc>();
      if (_province != null) {
        bloc.add(ReportFormProvinceSelected(_province!.id));
      }
      for (final r in _items) {
        if (r.brand != null) bloc.add(ReportFormBrandSelected(r.brand!.id));
      }
    } catch (_) {
      // Abaikan; form tetap bisa dipakai sebagai create.
    }
  }

  @override
  void dispose() {
    for (final r in _items) {
      r.dispose();
    }
    super.dispose();
  }

  double get _grandTotal =>
      _items.fold(0, (sum, r) => sum + r.subtotal);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_province == null || _city == null || _outlet == null) {
      AppSnackbar.error(context, 'Lengkapi data header (provinsi, kota, outlet).');
      return;
    }
    if (_accountType == null || _channel == null) {
      AppSnackbar.error(context, 'Pilih tipe akun & channel.');
      return;
    }
    // Validasi item.
    final inputs = <ReportItemInput>[];
    for (var i = 0; i < _items.length; i++) {
      final r = _items[i];
      final no = i + 1;
      if (r.brand == null || r.product == null) {
        AppSnackbar.error(context, 'Item $no: pilih brand & produk dulu.');
        return;
      }
      final qty = int.tryParse(r.qty.text.trim()) ?? 0;
      final price = Formatters.stripThousands(r.price.text);
      if (qty <= 0) {
        AppSnackbar.error(context, 'Item $no: qty harus lebih dari 0.');
        return;
      }
      if (price.isEmpty || int.parse(price) <= 0) {
        AppSnackbar.error(context, 'Item $no: harga satuan harus diisi.');
        return;
      }
      // Cegah error server "discount out of range": markup = ((harga-HET)/HET)*100
      // harus muat di kolom DB (maks 999,99%). HET juga tidak boleh 0.
      final het = r.product!.het;
      if (het <= 0) {
        AppSnackbar.error(context,
            'Item $no: HET produk tidak valid (Rp 0). Pilih produk lain.');
        return;
      }
      final priceVal = int.parse(price);
      final markup = ((priceVal - het) / het) * 100;
      if (markup > _maxMarkupPercent) {
        AppSnackbar.error(
          context,
          'Item $no: harga satuan (${Formatters.rupiah(priceVal)}) terlalu tinggi '
          'dibanding HET (${Formatters.rupiah(het)}). Periksa kembali harga.',
        );
        return;
      }
      inputs.add(ReportItemInput(
        brandId: r.brand!.id,
        productId: r.product!.id,
        quantity: qty,
        unitPrice: price,
      ));
    }

    final distributor = context.read<ReportFormBloc>().state.distributor;
    if (distributor == null) {
      AppSnackbar.error(context, 'Data distributor belum siap. Coba lagi.');
      return;
    }

    final payload = ReportPayload(
      date: Formatters.apiDate(_date),
      distributorId: distributor.id,
      accountType: _accountType!,
      channel: _channel!,
      provinceId: _province!.id,
      cityId: _city!.id,
      outletId: _outlet!.id,
      items: inputs,
    );

    context
        .read<ReportFormBloc>()
        .add(ReportFormSubmitted(payload, groupId: widget.groupId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReportFormBloc, ReportFormState>(
      listenWhen: (p, c) =>
          p.successMessage != c.successMessage ||
          (p.errorMessage != c.errorMessage && c.errorMessage != null),
      listener: (context, state) {
        if (state.successMessage != null) {
          AppSnackbar.success(context, state.successMessage!);
          Navigator.of(context).pop(true);
        } else if (state.errorMessage != null && !state.submitting) {
          AppSnackbar.error(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(_isEdit ? 'Edit Laporan' : 'Buat Laporan'),
          ),
          body: switch (state.status) {
            ReportFormStatus.loading || ReportFormStatus.initial =>
              const Center(child: CircularProgressIndicator()),
            ReportFormStatus.failure => EmptyState.error(
                message: state.errorMessage,
                onRetry: () =>
                    context.read<ReportFormBloc>().add(const ReportFormStarted()),
              ),
            ReportFormStatus.ready => _buildForm(context, state),
          },
          bottomNavigationBar: state.status == ReportFormStatus.ready
              ? _buildBottomBar(context, state)
              : null,
        );
      },
    );
  }

  Widget _buildForm(BuildContext context, ReportFormState state) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle(context, 'Informasi Transaksi'),
          // Tanggal.
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Tanggal',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              child: Text(Formatters.dateMedium(_date)),
            ),
          ),
          const SizedBox(height: 12),
          // Distributor (read-only).
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Distributor',
              prefixIcon: Icon(Icons.business_outlined),
            ),
            child: Text(state.distributor?.name ?? '-'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _accountType,
                  decoration: const InputDecoration(labelText: 'Tipe Akun'),
                  items: const [
                    DropdownMenuItem(value: 'GT', child: Text('GT')),
                    DropdownMenuItem(value: 'MT', child: Text('MT')),
                  ],
                  onChanged: (v) => setState(() => _accountType = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _channel,
                  decoration: const InputDecoration(labelText: 'Channel'),
                  items: const [
                    DropdownMenuItem(value: 'Direct', child: Text('Direct')),
                    DropdownMenuItem(
                        value: 'Indirect', child: Text('Indirect')),
                  ],
                  onChanged: (v) => setState(() => _channel = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Province → City cascading.
          _dropdownRef(
            label: 'Provinsi',
            value: _province,
            items: state.provinces,
            onChanged: (v) {
              setState(() {
                _province = v;
                _city = null; // reset kota saat provinsi berubah
              });
              if (v != null) {
                context.read<ReportFormBloc>().add(ReportFormProvinceSelected(v.id));
              }
            },
          ),
          const SizedBox(height: 12),
          _dropdownRef(
            label: 'Kota',
            value: _city,
            items: state.citiesOf(_province?.id),
            enabled: _province != null,
            onChanged: (v) => setState(() => _city = v),
          ),
          const SizedBox(height: 12),
          _dropdownRef(
            label: 'Outlet',
            value: _outlet,
            items: state.outlets,
            onChanged: (v) => setState(() => _outlet = v),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionTitle(context, 'Item Penjualan'),
              TextButton.icon(
                onPressed: () => setState(() => _items.add(_ItemRow())),
                icon: const Icon(Icons.add),
                label: const Text('Tambah'),
              ),
            ],
          ),
          ...List.generate(_items.length, (i) => _buildItemCard(context, state, i)),
        ],
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, ReportFormState state, int index) {
    final row = _items[index];
    final products = state.productsOf(row.brand?.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Item ${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                if (_items.length > 1)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.delete_outline,
                        color: Theme.of(context).colorScheme.error),
                    onPressed: () => setState(() {
                      _items.removeAt(index).dispose();
                    }),
                  ),
              ],
            ),
            _dropdownRef(
              label: 'Brand',
              value: row.brand,
              items: state.brands,
              onChanged: (v) {
                setState(() {
                  row.brand = v;
                  row.product = null;
                });
                if (v != null) {
                  context.read<ReportFormBloc>().add(ReportFormBrandSelected(v.id));
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ProductRef>(
              initialValue: products.contains(row.product) ? row.product : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Produk'),
              items: products
                  .map((p) => DropdownMenuItem(
                        value: p,
                        child: Text(
                          '${p.name} · HET ${Formatters.rupiah(p.het)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: row.brand == null
                  ? null
                  : (v) => setState(() {
                        row.product = v;
                        if (v != null && row.price.text.isEmpty) {
                          row.price.text = Formatters.thousands(v.het);
                        }
                      }),
            ),
            if (row.product != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.sell_outlined,
                      size: 16, color: Theme.of(context).colorScheme.outline),
                  const SizedBox(width: 6),
                  Text(
                    'HET: ${Formatters.rupiah(row.product!.het)}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: row.qty,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Qty'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: row.price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Harga Satuan',
                      prefixText: 'Rp ',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Subtotal: ${Formatters.rupiah(row.subtotal)}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, ReportFormState state) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, 12 + MediaQuery.viewPaddingOf(context).bottom),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total', style: TextStyle(fontSize: 16)),
              Text(
                Formatters.rupiah(_grandTotal),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: _isEdit ? 'Simpan Perubahan' : 'Simpan Laporan',
            loading: state.submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      );

  Widget _dropdownRef({
    required String label,
    required NamedRef? value,
    required List<NamedRef> items,
    required ValueChanged<NamedRef?> onChanged,
    bool enabled = true,
  }) {
    // Guard: hanya pakai value bila ada di items (hindari assertion).
    final safeValue = items.contains(value) ? value : null;
    return DropdownButtonFormField<NamedRef>(
      initialValue: safeValue,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items
          .map((e) => DropdownMenuItem(
                value: e,
                child: Text(e.name, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: enabled ? onChanged : null,
    );
  }
}
