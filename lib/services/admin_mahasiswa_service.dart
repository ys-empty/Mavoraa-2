import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/mavora_supabase.dart';

class AdminMahasiswaService {
  SupabaseClient get _client => MavoraSupabase.client;

  Future<List<Map<String, dynamic>>> getMahasiswa({
    String search = '',
    String status = 'semua',
  }) async {
    dynamic query = _client
        .from('mahasiswa')
        .select('id, nim, nama, email, nomor_whatsapp, status');

    if (status != 'semua') {
      query = query.eq('status', status);
    }

    final keyword = search.trim().replaceAll(',', ' ').replaceAll('%', '');
    if (keyword.isNotEmpty) {
      query = query.or('nama.ilike.%$keyword%,nim.ilike.%$keyword%');
    }

    final rows = await query.order('nama');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> ubahStatusMahasiswa({
    required String idMahasiswa,
    required String status,
  }) async {
    if (status != 'aktif' && status != 'ditangguhkan') {
      throw ArgumentError.value(status, 'status', 'Status tidak valid.');
    }

    await _client.rpc(
      'mavora_admin_ubah_status_mahasiswa',
      params: {
        'p_id_mahasiswa': idMahasiswa,
        'p_status': status,
      },
    );

    // Verifikasi hasil melalui database; jangan menganggap RPC berhasil
    // hanya karena request tidak melempar exception.
    final updated = await _client
        .from('mahasiswa')
        .select('id, status')
        .eq('id', idMahasiswa)
        .maybeSingle();

    if (updated == null || updated['status']?.toString() != status) {
      throw Exception('Status mahasiswa belum berubah. Periksa respons RPC dan izin RLS.');
    }
  }
}
