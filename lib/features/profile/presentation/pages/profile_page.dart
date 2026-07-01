import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/named_ref.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/data/models/user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../shell/presentation/active_tab_scope.dart';

/// Halaman Profil: identitas user, info kepegawaian, penempatan, & toko.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<User> _profile;
  late Future<List<NamedRef>> _outlets;

  @override
  void initState() {
    super.initState();
    final repo = context.read<AuthRepository>();
    _profile = repo.fetchProfile();
    _outlets = repo.myOutlets();
  }

  void _reloadOutlets() {
    setState(() {
      _outlets = context.read<AuthRepository>().myOutlets();
    });
  }

  /// Muat ulang profil & daftar toko (dipicu saat tab Profil kembali aktif).
  void _reloadAll() {
    final repo = context.read<AuthRepository>();
    setState(() {
      _profile = repo.fetchProfile();
      _outlets = repo.myOutlets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cached = context.select((AuthBloc b) => b.state.user);

    return RefreshOnVisible(
      branchIndex: 3,
      onVisible: (_) => _reloadAll(),
      child: FutureBuilder<User>(
        future: _profile,
        builder: (context, snapshot) {
          final scheme = Theme.of(context).colorScheme;
          // Tampilkan data /profile (lengkap dgn KAM); selagi memuat / gagal,
          // pakai user cache dari login.
          final user = snapshot.data ?? cached;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Header(user: user),
              const SizedBox(height: 20),

              // Informasi pribadi.
              _Section(
                title: 'Informasi Pribadi',
                children: [
                  _InfoTile(
                    icon: Icons.badge_outlined,
                    label: 'NIK',
                    value: user?.profile?.nik,
                  ),
                  _InfoTile(
                    icon: Icons.phone_outlined,
                    label: 'Telepon',
                    value: user?.profile?.phone,
                  ),
                  _InfoTile(
                    icon: Icons.wc_outlined,
                    label: 'Jenis Kelamin',
                    value: user?.profile?.gender,
                  ),
                  _InfoTile(
                    icon: Icons.home_outlined,
                    label: 'Alamat',
                    value: user?.profile?.address,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Kepegawaian & penempatan.
              _Section(
                title: 'Kepegawaian',
                children: [
                  _InfoTile(
                    icon: Icons.work_outline,
                    label: 'Status',
                    value: user?.profile?.employmentStatus,
                  ),
                  _InfoTile(
                    icon: Icons.event_outlined,
                    label: 'Bergabung',
                    value: _date(user?.profile?.joinDate),
                  ),
                  _InfoTile(
                    icon: Icons.business_outlined,
                    label: 'Distributor',
                    value: user?.distributor?.name,
                  ),
                  _InfoTile(
                    icon: Icons.supervisor_account_outlined,
                    label: 'RBS',
                    value: user?.rbsName,
                  ),
                  _InfoTile(
                    icon: Icons.account_circle_outlined,
                    label: 'KAM',
                    value: user?.kamName,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Toko / outlet yang di-assign.
              _OutletsSection(future: _outlets, onRetry: _reloadOutlets),
              const SizedBox(height: 24),

              OutlinedButton.icon(
                onPressed: () =>
                    context.read<AuthBloc>().add(const AuthLogoutRequested()),
                icon: Icon(Icons.logout, color: scheme.error),
                label: Text('Logout', style: TextStyle(color: scheme.error)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                ),
              ),
              const SizedBox(height: 12),
            ],
          );
        },
      ),
    );
  }

  /// Format tanggal ISO (`1995-04-12`) → tampilan ramah; null/invalid → null.
  String? _date(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final d = DateTime.tryParse(raw);
    return d == null ? raw : Formatters.dateFull(d);
  }
}

/// Kepala profil: avatar (foto bila ada), nama, email, badge role.
class _Header extends StatelessWidget {
  const _Header({this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photo = user?.photoUrl;
    final hasPhoto = photo != null && photo.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: Colors.white,
            backgroundImage: hasPhoto ? NetworkImage(photo) : null,
            child: hasPhoto
                ? null
                : Icon(Icons.person, size: 48, color: scheme.primary),
          ),
          const SizedBox(height: 12),
          Text(
            user?.name ?? '-',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            user?.email ?? '-',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              (user?.role ?? 'ba').toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu bersection dengan judul.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }
}

/// Section daftar toko/outlet (data async dari /me/outlets).
class _OutletsSection extends StatelessWidget {
  const _OutletsSection({required this.future, required this.onRetry});

  final Future<List<NamedRef>> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<List<NamedRef>>(
      future: future,
      builder: (context, snap) {
        final outlets = snap.data ?? const <NamedRef>[];
        final count =
            snap.connectionState == ConnectionState.done && !snap.hasError
            ? ' (${outlets.length})'
            : '';

        Widget body;
        if (snap.connectionState == ConnectionState.waiting) {
          body = const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          );
        } else if (snap.hasError) {
          body = Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: scheme.error, size: 20),
                const SizedBox(width: 10),
                const Expanded(child: Text('Gagal memuat toko.')),
                TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
              ],
            ),
          );
        } else if (outlets.isEmpty) {
          body = Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Belum ada toko yang ditugaskan.',
              style: TextStyle(color: scheme.outline),
            ),
          );
        } else {
          body = Column(
            children: [
              for (var i = 0; i < outlets.length; i++) ...[
                if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 2,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      Icons.storefront_outlined,
                      color: scheme.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    outlets[i].name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'Toko / Outlet$count',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Card(child: body),
          ],
        );
      },
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 14),
          Text(label, style: TextStyle(color: scheme.outline)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              (value == null || value!.isEmpty) ? '-' : value!,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
