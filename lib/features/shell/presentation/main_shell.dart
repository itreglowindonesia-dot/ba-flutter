import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../notifications/presentation/bloc/notifications_bloc.dart';
import 'active_tab_scope.dart';

/// Kerangka utama aplikasi: AppBar + NavigationBar 4 tab.
///
/// Memakai [StatefulNavigationShell] dari go_router agar tiap tab menjaga
/// state navigasinya sendiri.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _titles = ['Dashboard', 'Absensi', 'Laporan', 'Profil'];

  /// Berdetak tiap kali tombol muat ulang ditekan; halaman aktif menyimaknya
  /// (via [ActiveTabScope]/[RefreshOnVisible]) untuk memuat ulang datanya.
  final _reloadBus = ValueNotifier<int>(0);

  @override
  void dispose() {
    _reloadBus.dispose();
    super.dispose();
  }

  void _onTap(int index) {
    widget.navigationShell.goBranch(
      index,
      // Tap tab yang sama → kembali ke root tab tersebut.
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _reloadCurrentPage() => _reloadBus.value++;

  @override
  Widget build(BuildContext context) {
    final index = widget.navigationShell.currentIndex;

    return BlocProvider(
      create: (context) =>
          DashboardBloc(context.read<DashboardRepository>())
            ..add(const DashboardLoadRequested()),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_titles[index]),
          actions: [
            // Muat ulang data halaman yang sedang aktif.
            _ReloadButton(onPressed: _reloadCurrentPage),
            BlocBuilder<NotificationsBloc, NotificationsState>(
              buildWhen: (p, c) => p.unreadCount != c.unreadCount,
              builder: (context, state) => _NotificationButton(
                count: state.unreadCount,
                onTap: () => context.push(AppRoutes.notifications),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: ActiveTabScope(
          index: index,
          reload: _reloadBus,
          child: widget.navigationShell,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: _onTap,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.fingerprint_outlined),
              selectedIcon: Icon(Icons.fingerprint),
              label: 'Absensi',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Laporan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol muat ulang halaman aktif. Ikon berputar sekali tiap ditekan sebagai
/// umpan balik; halaman itu sendiri menampilkan indikator memuat datanya.
class _ReloadButton extends StatefulWidget {
  const _ReloadButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_ReloadButton> createState() => _ReloadButtonState();
}

class _ReloadButtonState extends State<_ReloadButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _tap() {
    _spin.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Muat ulang halaman',
      onPressed: _tap,
      icon: RotationTransition(turns: _spin, child: const Icon(Icons.refresh)),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notifikasi',
      onPressed: onTap,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
