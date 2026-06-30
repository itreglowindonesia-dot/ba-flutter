import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../bloc/attendance_history_bloc.dart';
import '../pages/attendance_detail_page.dart';
import 'attendance_history_tile.dart';

/// Tab "Riwayat": daftar absensi dengan filter tanggal & pagination.
class AttendanceHistoryView extends StatefulWidget {
  const AttendanceHistoryView({super.key});

  @override
  State<AttendanceHistoryView> createState() => _AttendanceHistoryViewState();
}

class _AttendanceHistoryViewState extends State<AttendanceHistoryView> {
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
      context
          .read<AttendanceHistoryBloc>()
          .add(const AttendanceHistoryMoreRequested());
    }
  }

  Future<void> _pickRange() async {
    final bloc = context.read<AttendanceHistoryBloc>();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: DateTimeRange(
        start: DateTime(2026, 6, 22),
        end: DateTime(2026, 6, 29),
      ),
    );
    if (range != null) {
      bloc.add(AttendanceHistoryFilterApplied(
        fromDate: Formatters.apiDate(range.start),
        toDate: Formatters.apiDate(range.end),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _FilterBar(onTap: _pickRange),
        Expanded(
          child: BlocBuilder<AttendanceHistoryBloc, AttendanceHistoryState>(
            builder: (context, state) {
              return RefreshIndicator(
                onRefresh: () async => context
                    .read<AttendanceHistoryBloc>()
                    .add(const AttendanceHistoryRefreshed()),
                child: switch (state.status) {
                  HistoryStatus.loading || HistoryStatus.initial =>
                    const ListLoadingShimmer(),
                  HistoryStatus.failure when state.items.isEmpty =>
                    _errorList(context, state.errorMessage),
                  _ when state.items.isEmpty => _emptyList(),
                  _ => _list(state),
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _list(AttendanceHistoryState state) {
    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: state.items.length + (state.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final item = state.items[index];
        return AttendanceHistoryTile(
          item: item,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AttendanceDetailPage(id: item.id),
            ),
          ),
        );
      },
    );
  }

  Widget _emptyList() => ListView(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.55,
            child: const EmptyState(
              title: 'Belum ada riwayat',
              message: 'Catatan absensi Anda akan tampil di sini.',
              icon: Icons.history,
            ),
          ),
        ],
      );

  Widget _errorList(BuildContext context, String? message) => ListView(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.55,
            child: EmptyState.error(
              message: message,
              onRetry: () => context
                  .read<AttendanceHistoryBloc>()
                  .add(const AttendanceHistoryStarted()),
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
    return BlocBuilder<AttendanceHistoryBloc, AttendanceHistoryState>(
      buildWhen: (p, c) => p.fromDate != c.fromDate || p.toDate != c.toDate,
      builder: (context, state) {
        final label = state.hasFilter
            ? '${state.fromDate ?? '...'} → ${state.toDate ?? '...'}'
            : 'Filter Tanggal';
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.date_range),
                  label: Text(label, overflow: TextOverflow.ellipsis),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    backgroundColor: state.hasFilter
                        ? Theme.of(context)
                            .colorScheme
                            .primaryContainer
                            .withValues(alpha: 0.4)
                        : null,
                  ),
                ),
              ),
              if (state.hasFilter) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Hapus filter',
                  onPressed: () => context
                      .read<AttendanceHistoryBloc>()
                      .add(const AttendanceHistoryFilterApplied(clear: true)),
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
