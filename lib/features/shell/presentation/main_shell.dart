import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../notifications/presentation/bloc/notifications_bloc.dart';

/// Kerangka utama aplikasi: AppBar + NavigationBar 4 tab.
///
/// Memakai [StatefulNavigationShell] dari go_router agar tiap tab menjaga
/// state navigasinya sendiri.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _titles = ['Dashboard', 'Absensi', 'Laporan', 'Profil'];

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      // Tap tab yang sama → kembali ke root tab tersebut.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final index = navigationShell.currentIndex;

    return BlocProvider(
      create: (context) => DashboardBloc(context.read<DashboardRepository>())
        ..add(const DashboardLoadRequested()),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_titles[index]),
          actions: [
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
        body: navigationShell,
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
