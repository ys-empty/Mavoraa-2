import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/mavora_supabase.dart';

/// Layanan baca-saja untuk pemantauan seluruh produk oleh Super Admin.
class AdminProdukService {
  SupabaseClient get _client => MavoraSupabase.client;

  static const String bucket = 'mavora-public';

  Future<List<Map<String, dynamic>>> getProduk() async {
    final rows = await _client
        .from('view_katalog_produk')
        .select(
          'id_produk,id_mahasiswa,id_kategori,id_toko,nama_kategori,'
          'nama_produk,deskripsi,harga,kondisi,lokasi_cod,status_produk,'
          'jumlah_dilihat,dibuat_pada,diperbarui_pada,nama_penjual,'
          'username_penjual,bio_penjual,foto_profil_path,nama_toko,'
          'whatsapp_penjual,alamat_toko,latitude_toko,longitude_toko,'
          'foto_toko_path,foto_utama',
        )
        .order('dibuat_pada', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  String getFotoUrl(String? storagePath) {
    final path = storagePath?.trim() ?? '';
    if (path.isEmpty) return '';
    if (path.startsWith('https://') || path.startsWith('http://')) {
      return path;
    }
    return _client.storage.from(bucket).getPublicUrl(path);
  }
}
