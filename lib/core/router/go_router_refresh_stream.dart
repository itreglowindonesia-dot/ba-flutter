import 'dart:async';

import 'package:flutter/foundation.dart';

/// Menjembatani Stream (mis. `bloc.stream`) ke `Listenable` untuk
/// `GoRouter.refreshListenable`, sehingga redirect dievaluasi ulang setiap
/// state berubah.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (_) => notifyListeners(),
        );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
