import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/mavora_supabase.dart';

/// Statistik dashboard yang dihitung dari baris asli Supabase.
class AdminDashboardStats {
  final int totalMahasiswa;
  final int mahasiswaAktif;
  final int mahasiswaDitangguhkan;
  final int totalProduk;
  final int produkTersedia;
  final int produkTerjual;
  final int totalToko;

  const AdminDashboardStats({
    required this.totalMahasiswa,
    required this.mahasiswaAktif,
    required this.mahasiswaDitangguhkan,
    required this.totalProduk,
    required this.produkTersedia,
    required this.produkTerjual,
    required this.totalToko,
  });
}

class AdminService {
  SupabaseClient get _client => MavoraSupabase.client;

  Future<AdminDashboardStats> getDashboardStats() async {
    // Query hanya membaca kolom yang diperlukan untuk menghitung statistik.
    // RLS Supabase tetap berlaku; akun harus sudah terverifikasi sebagai admin.
    final results = await Future.wait<List<Map<String, dynamic>>>([
      _client.from('mahasiswa').select('status'),
      _client.from('produk').select('status_produk'),
      _client.from('toko').select('id_toko'),
    ]);

    final mahasiswa = results[0];
    final produk = results[1];
    final toko = results[2];

    final mahasiswaAktif = mahasiswa
        .where((row) => row['status']?.toString() == 'aktif')
        .length;
    final mahasiswaDitangguhkan = mahasiswa
        .where((row) => row['status']?.toString() == 'ditangguhkan')
        .length;
    final produkTersedia = produk
        .where((row) => row['status_produk']?.toString() == 'tersedia')
        .length;
    final produkTerjual = produk
        .where((row) => row['status_produk']?.toString() == 'terjual')
        .length;

    return AdminDashboardStats(
      totalMahasiswa: mahasiswa.length,
      mahasiswaAktif: mahasiswaAktif,
      mahasiswaDitangguhkan: mahasiswaDitangguhkan,
      totalProduk: produk.length,
      produkTersedia: produkTersedia,
      produkTerjual: produkTerjual,
      totalToko: toko.length,
    );
  }
}
