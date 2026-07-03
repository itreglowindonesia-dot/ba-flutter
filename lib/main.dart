import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/notifications/checkout_reminder_service.dart';

import 'core/config/app_constants.dart';
import 'core/network/dio_client.dart';
import 'core/router/app_router.dart';
import 'core/storage/check_in_store.dart';
import 'core/storage/daily_notify_store.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_api_service.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/attendance/data/attendance_api_service.dart';
import 'features/attendance/data/attendance_reminder_scheduler.dart';
import 'features/attendance/data/attendance_repository.dart';
import 'features/attendance_request/data/attendance_request_api_service.dart';
import 'features/attendance_request/data/attendance_request_repository.dart';
import 'features/dashboard/data/dashboard_api_service.dart';
import 'features/dashboard/data/dashboard_repository.dart';
import 'features/notifications/data/notifications_api_service.dart';
import 'features/notifications/data/notifications_repository.dart';
import 'features/notifications/presentation/bloc/notifications_bloc.dart';
import 'features/reports/data/reports_api_service.dart';
import 'features/reports/data/reports_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi data locale untuk format tanggal Indonesia.
  await initializeDateFormatting(AppConstants.localeId, null);

  runApp(const BaApp());
}

class BaApp extends StatefulWidget {
  const BaApp({super.key});

  @override
  State<BaApp> createState() => _BaAppState();
}

class _BaAppState extends State<BaApp> {
  late final TokenStorage _tokenStorage;
  late final DioClient _dioClient;
  late final AuthRepository _authRepository;
  late final DashboardRepository _dashboardRepository;
  late final AttendanceRepository _attendanceRepository;
  late final CheckoutReminderService _checkoutReminder;
  late final AttendanceReminderScheduler _attendanceReminderScheduler;
  late final AttendanceRequestRepository _attendanceRequestRepository;
  late final ReportsRepository _reportsRepository;
  late final NotificationsRepository _notificationsRepository;
  late final AuthBloc _authBloc;
  late final NotificationsBloc _notificationsBloc;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    _tokenStorage = TokenStorage(const FlutterSecureStorage());
    _dioClient = DioClient(_tokenStorage);
    _authRepository = AuthRepository(
      AuthApiService(_dioClient.dio),
      _tokenStorage,
    );
    _reportsRepository = ReportsRepository(ReportsApiService(_dioClient.dio));
    _dashboardRepository = DashboardRepository(
      DashboardApiService(_dioClient.dio),
      _reportsRepository,
    );
    _attendanceRepository = AttendanceRepository(
      AttendanceApiService(_dioClient.dio),
      CheckInStore(const FlutterSecureStorage()),
    );
    _checkoutReminder = CheckoutReminderService(
      FlutterLocalNotificationsPlugin(),
    );
    // Inisialisasi + minta izin notifikasi di latar (tak memblok startup).
    _checkoutReminder.init().then(
      (_) => _checkoutReminder.requestPermissions(),
    );
    _attendanceReminderScheduler = AttendanceReminderScheduler(
      _attendanceRepository,
      _checkoutReminder,
      DailyNotifyStore(const FlutterSecureStorage()),
    );
    _attendanceRequestRepository = AttendanceRequestRepository(
      AttendanceRequestApiService(_dioClient.dio),
    );
    _notificationsRepository = NotificationsRepository(
      NotificationsApiService(_dioClient.dio),
    );
    _authBloc = AuthBloc(_authRepository)..add(const AuthCheckRequested());
    _notificationsBloc = NotificationsBloc(_notificationsRepository);

    // Hubungkan 401 dari interceptor → paksa logout via AuthBloc.
    _dioClient.onUnauthorized = () => _authBloc.add(const AuthSessionExpired());

    _router = buildRouter(_authBloc);
  }

  @override
  void dispose() {
    _notificationsBloc.close();
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: _authRepository),
        RepositoryProvider.value(value: _dashboardRepository),
        RepositoryProvider.value(value: _attendanceRepository),
        RepositoryProvider.value(value: _checkoutReminder),
        RepositoryProvider.value(value: _attendanceReminderScheduler),
        RepositoryProvider.value(value: _attendanceRequestRepository),
        RepositoryProvider.value(value: _reportsRepository),
        RepositoryProvider.value(value: _notificationsRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _authBloc),
          BlocProvider.value(value: _notificationsBloc),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          // Muat notifikasi saat login; bersihkan saat logout.
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.status == AuthStatus.authenticated) {
              _notificationsBloc.add(const NotificationsRequested());
              // Jadwalkan pengingat absensi (mis. check-in) walau user belum
              // membuka tab Absensi. Berjalan di latar; gagal diabaikan.
              _attendanceReminderScheduler.refresh();
            } else if (state.status == AuthStatus.unauthenticated) {
              _notificationsBloc.add(const NotificationsCleared());
            }
          },
          child: MaterialApp.router(
            title: 'Reporting BA',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.light,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
