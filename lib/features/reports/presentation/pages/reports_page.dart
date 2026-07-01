import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../shell/presentation/active_tab_scope.dart';
import '../../data/reports_repository.dart';
import '../bloc/reports_list_bloc.dart';
import '../widgets/report_card.dart';
import '../widgets/report_filter_sheet.dart';
import 'report_detail_page.dart';
import 'report_form_page.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ReportsListBloc(context.read<ReportsRepository>())
            ..add(const ReportsListStarted()),
      // Muat ulang daftar saat user kembali ke tab Laporan (index 2).
      child: RefreshOnVisible(
        branchIndex: 2,
        onVisible: (ctx) =>
            ctx.read<ReportsListBloc>().add(const ReportsListRefreshed()),
        child: const _ReportsView(),
      ),
    );
  }
}

class _ReportsView extends StatefulWidget {
  const _ReportsView();

  @override
  State<_ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<_ReportsView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      context.read<ReportsListBloc>().add(const ReportsListMoreRequested());
    }
  }

  Future<void> _openFilter() async {
    final bloc = context.read<ReportsListBloc>();
    final state = bloc.state;
    final outlets = await context.read<ReportsRepository>().outlets();
    if (!mounted) return;

    final result = await showModalBottomSheet<ReportFilterResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportFilterSheet(
        outlets: outlets,
        initialOutlet: outlets
            .where((o) => o.id == state.outletId)
            .cast<dynamic>()
            .firstOrNull,
      ),
    );
    if (result == null) return;

    if (result.clear) {
      bloc.add(const ReportsListFilterApplied(clear: true));
    } else {
      bloc.add(
        ReportsListFilterApplied(
          fromDate: result.from == null
              ? null
              : Formatters.apiDate(result.from!),
          toDate: result.to == null ? null : Formatters.apiDate(result.to!),
          outletId: result.outlet?.id,
        ),
      );
    }
  }

  Future<void> _openForm({String? groupId}) async {
    final bloc = context.read<ReportsListBloc>();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ReportFormPage(groupId: groupId)),
    );
    if (changed == true) bloc.add(const ReportsListRefreshed());
  }

  Future<void> _openDetail(String groupId) async {
    final bloc = context.read<ReportsListBloc>();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ReportDetailPage(groupId: groupId)),
    );
    if (changed == true) bloc.add(const ReportsListRefreshed());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Buat Laporan'),
      ),
      body: Column(
        children: [
          _FilterBar(onTap: _openFilter),
          Expanded(
            child: BlocBuilder<ReportsListBloc, ReportsListState>(
              builder: (context, state) {
                return RefreshIndicator(
                  onRefresh: () async => context.read<ReportsListBloc>().add(
                    const ReportsListRefreshed(),
                  ),
                  child: switch (state.status) {
                    ReportsListStatus.loading ||
                    ReportsListStatus.initial => const ListLoadingShimmer(),
                    ReportsListStatus.failure when state.items.isEmpty =>
                      _errorList(context, state.errorMessage),
                    _ when state.items.isEmpty => _emptyList(),
                    _ => _list(state),
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(ReportsListState state) {
    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: state.items.length + (state.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final report = state.items[index];
        return ReportCard(
          report: report,
          onTap: () => _openDetail(report.groupId),
        );
      },
    );
  }

  Widget _emptyList() => ListView(
    children: [
      SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: const EmptyState(
          title: 'Belum ada laporan',
          message: 'Ketuk "Buat Laporan" untuk menambah transaksi.',
          icon: Icons.receipt_long_outlined,
        ),
      ),
    ],
  );

  Widget _errorList(BuildContext context, String? message) => ListView(
    children: [
      SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: EmptyState.error(
          message: message,
          onRetry: () =>
              context.read<ReportsListBloc>().add(const ReportsListStarted()),
        ),
      ),
    ],
  );
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReportsListBloc, ReportsListState>(
      buildWhen: (p, c) =>
          p.fromDate != c.fromDate ||
          p.toDate != c.toDate ||
          p.outletId != c.outletId,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.filter_list),
                  label: Text(state.hasFilter ? 'Filter Aktif' : 'Filter'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    backgroundColor: state.hasFilter
                        ? Theme.of(
                            context,
                          ).colorScheme.primaryContainer.withValues(alpha: 0.4)
                        : null,
                  ),
                ),
              ),
              if (state.hasFilter) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Hapus filter',
                  onPressed: () => context.read<ReportsListBloc>().add(
                    const ReportsListFilterApplied(clear: true),
                  ),
                  icon: const Icon(Icons.close),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
