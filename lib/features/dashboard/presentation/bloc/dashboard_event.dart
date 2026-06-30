part of 'dashboard_bloc.dart';

sealed class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => const [];
}

/// Muat data dashboard pertama kali (menampilkan shimmer).
class DashboardLoadRequested extends DashboardEvent {
  const DashboardLoadRequested();
}

/// Refresh data (pull-to-refresh) tanpa shimmer penuh.
class DashboardRefreshRequested extends DashboardEvent {
  const DashboardRefreshRequested();
}
