import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../data/attendance_request_repository.dart';
import '../bloc/attendance_request_list_bloc.dart';
import '../widgets/attendance_request_tile.dart';
import 'attendance_request_form_page.dart';

/// Halaman Pengajuan Absensi: riwayat pengajuan + tombol buat pengajuan baru.
class AttendanceRequestPage extends StatelessWidget {
  const AttendanceRequestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AttendanceRequestListBloc(context.read<AttendanceRequestRepository>())
            ..add(const AttendanceRequestListStarted()),
      child: const _RequestView(),
    );
  }
}

class _RequestView extends StatefulWidget {
  const _RequestView();

  @override
  State<_RequestView> createState() => _RequestViewState();
}

class _RequestViewState extends State<_RequestView> {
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
          .read<AttendanceRequestListBloc>()
          .add(const AttendanceRequestListMoreRequested());
    }
  }

  Future<void> _openForm() async {
    final bloc = context.read<AttendanceRequestListBloc>();
    final repo = context.read<AttendanceRequestRepository>();
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RepositoryProvider.value(
          value: repo,
          child: const AttendanceRequestFormPage(),
        ),
      ),
    );
    if (created == true) bloc.add(const AttendanceRequestListRefreshed());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengajuan Absensi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Buat Pengajuan'),
      ),
      body: BlocBuilder<AttendanceRequestListBloc, AttendanceRequestListState>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () async => context
                .read<AttendanceRequestListBloc>()
                .add(const AttendanceRequestListRefreshed()),
            child: switch (state.status) {
              RequestListStatus.loading || RequestListStatus.initial =>
                const ListLoadingShimmer(),
              RequestListStatus.failure when state.items.isEmpty =>
                _errorList(context, state.errorMessage),
              _ when state.items.isEmpty => _emptyList(),
              _ => _list(state),
            },
          );
        },
      ),
    );
  }

  Widget _list(AttendanceRequestListState state) {
    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: state.items.length + (state.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return AttendanceRequestTile(item: state.items[index]);
      },
    );
  }

  Widget _emptyList() => ListView(
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: const EmptyState(
              title: 'Belum ada pengajuan',
              message: 'Ketuk "Buat Pengajuan" untuk mengajukan absensi manual.',
              icon: Icons.assignment_outlined,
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
              onRetry: () => context
                  .read<AttendanceRequestListBloc>()
                  .add(const AttendanceRequestListStarted()),
            ),
          ),
        ],
      );
}
