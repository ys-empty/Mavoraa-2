import 'package:flutter/material.dart';

import '../../services/admin_service.dart';
import '../../services/mavora_auth_service.dart';
import 'admin_mahasiswa_screen.dart';
import 'admin_produk_screen.dart';
import 'admin_profil_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const AdminDashboardScreen({super.key, required this.onLogout});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const Color _primaryBlue = Color(0xFF0875E8);
  static const Color _lightBlue = Color(0xFFDCEEFF);

  late Future<Map<String, dynamic>?> _profileFuture;
  late Future<AdminDashboardStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _profileFuture = MavoraAuthService().getCurrentActiveStudent();
    _statsFuture = AdminService().getDashboardStats();
  }

  Future<void> _refresh() async {
    setState(_loadData);
    try {
      await Future.wait([_profileFuture, _statsFuture]);
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder masing-masing bagian.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MAVORA Admin',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            _buildWelcome(),
            const SizedBox(height: 20),

            _buildAdminMenu(),

            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ringkasan MAVORA',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder<AdminDashboardStats>(
              future: _statsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return _buildError(
                    'Statistik belum dapat dimuat. Periksa izin baca (RLS) '
                    'untuk tabel mahasiswa, produk, dan toko.',
                  );
                }

                final stats = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.55,
                      children: [
                        _StatCard(
                          title: 'Total Mahasiswa',
                          value: stats.totalMahasiswa,
                          icon: Icons.groups_rounded,
                          color: _primaryBlue,
                        ),
                        _StatCard(
                          title: 'Mahasiswa Aktif',
                          value: stats.mahasiswaAktif,
                          icon: Icons.verified_user_rounded,
                          color: const Color(0xFF168653),
                        ),
                        _StatCard(
                          title: 'Ditangguhkan',
                          value: stats.mahasiswaDitangguhkan,
                          icon: Icons.person_off_rounded,
                          color: const Color(0xFFD97706),
                        ),
                        _StatCard(
                          title: 'Total Produk',
                          value: stats.totalProduk,
                          icon: Icons.inventory_2_rounded,
                          color: const Color(0xFF7455C8),
                        ),
                        _StatCard(
                          title: 'Produk Tersedia',
                          value: stats.produkTersedia,
                          icon: Icons.shopping_bag_rounded,
                          color: const Color(0xFF168653),
                        ),
                        _StatCard(
                          title: 'Produk Terjual',
                          value: stats.produkTerjual,
                          icon: Icons.sell_rounded,
                          color: const Color(0xFFDB6B35),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _StatCard(
                      title: 'Total Toko',
                      value: stats.totalToko,
                      icon: Icons.storefront_rounded,
                      color: _primaryBlue,
                      wide: true,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Data diperbarui saat halaman dimuat atau disegarkan.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminMenu() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AdminMahasiswaScreen(),
                ),
              );
            },
            icon: const Icon(Icons.groups_rounded),
            label: const Text('Manajemen Mahasiswa'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AdminProdukScreen(),
                ),
              );
            },
            icon: const Icon(Icons.inventory_2_rounded),
            label: const Text('Monitoring Produk'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AdminProfilScreen(onLogout: widget.onLogout),
                ),
              );
            },
            icon: const Icon(Icons.admin_panel_settings_rounded),
            label: const Text('Profil Super Admin'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWelcome() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 130,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _buildError('Profil Super Admin tidak dapat dimuat.');
        }

        final profile = snapshot.data!;
        final nama = (profile['nama'] ?? 'Super Admin').toString();
        final nim = (profile['nim'] ?? '-').toString();

        return Column(
          children: [
            const CircleAvatar(
              radius: 34,
              backgroundColor: _lightBlue,
              child: Icon(
                Icons.admin_panel_settings_rounded,
                color: _primaryBlue,
                size: 38,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Selamat datang, $nama',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              'Super Admin MAVORA • $nim',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          ],
        );
      },
    );
  }

  Widget _buildError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF2C8C2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFC24132)),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int value;
  final IconData icon;
  final Color color;
  final bool wide;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EDF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
