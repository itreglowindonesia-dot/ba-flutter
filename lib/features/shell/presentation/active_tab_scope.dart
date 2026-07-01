import 'package:flutter/material.dart';

/// Menyiarkan indeks tab yang sedang aktif + sinyal reload manual ke seluruh
/// halaman di dalam shell.
///
/// Dipasang di atas `navigationShell` (lihat [MainShell]). Karena
/// [StatefulShellRoute.indexedStack] menyimpan semua tab dalam satu IndexedStack
/// seumur hidup app, halaman tidak pernah dibangun ulang saat berpindah tab.
/// Scope ini memberi sinyal ke tiap halaman kapan ia kembali aktif ([index])
/// atau saat user menekan tombol muat ulang ([reload]), sehingga bisa memuat
/// ulang data yang mungkin sudah basi.
class ActiveTabScope extends InheritedWidget {
  const ActiveTabScope({
    super.key,
    required this.index,
    required this.reload,
    required super.child,
  });

  /// Indeks tab yang sedang ditampilkan.
  final int index;

  /// Berdetak setiap kali user meminta muat ulang halaman aktif.
  final Listenable reload;

  static ActiveTabScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ActiveTabScope>();
    assert(scope != null, 'ActiveTabScope tidak ditemukan di atas widget ini.');
    return scope!;
  }

  @override
  bool updateShouldNotify(ActiveTabScope old) =>
      old.index != index || old.reload != reload;
}

/// Memanggil [onVisible] saat tab [branchIndex]:
/// - beralih dari tidak-aktif menjadi aktif (user kembali ke tab ini), atau
/// - sedang aktif dan user menekan tombol muat ulang (sinyal `reload`).
///
/// Tidak memanggil saat pertama kali dibangun agar tidak menduplikasi fetch
/// awal yang biasanya sudah dipicu di `BlocProvider.create`.
class RefreshOnVisible extends StatefulWidget {
  const RefreshOnVisible({
    super.key,
    required this.branchIndex,
    required this.onVisible,
    required this.child,
  });

  /// Indeks tab tempat halaman ini berada.
  final int branchIndex;

  /// Dipanggil saat tab kembali aktif / diminta muat ulang. Menerima
  /// [BuildContext] internal (di bawah para BlocProvider) sehingga aman untuk
  /// `context.read<Bloc>()`.
  final void Function(BuildContext context) onVisible;

  final Widget child;

  @override
  State<RefreshOnVisible> createState() => _RefreshOnVisibleState();
}

class _RefreshOnVisibleState extends State<RefreshOnVisible> {
  bool? _wasActive;
  Listenable? _reload;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = ActiveTabScope.of(context);
    final active = scope.index == widget.branchIndex;

    // Hanya picu saat transisi tidak-aktif -> aktif. Pemanggilan pertama
    // (_wasActive == null) sekadar mencatat status awal tanpa fetch.
    if (_wasActive == false && active) {
      widget.onVisible(context);
    }
    _wasActive = active;

    // Berlangganan sinyal reload manual (re-subscribe bila instansinya ganti).
    if (_reload != scope.reload) {
      _reload?.removeListener(_onReloadSignal);
      _reload = scope.reload;
      _reload!.addListener(_onReloadSignal);
    }
  }

  /// Tombol muat ulang ditekan → reload hanya halaman yang sedang aktif.
  void _onReloadSignal() {
    if (_wasActive == true && mounted) {
      widget.onVisible(context);
    }
  }

  @override
  void dispose() {
    _reload?.removeListener(_onReloadSignal);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
