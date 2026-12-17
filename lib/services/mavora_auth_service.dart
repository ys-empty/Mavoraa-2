import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/mavora_supabase.dart';

class MavoraAuthException implements Exception {
  final String message;

  const MavoraAuthException(this.message);

  @override
  String toString() => message;
}

/// Lapisan autentikasi Mavora.
///
/// Login tetap menggunakan NIM pada UI, sedangkan Supabase Auth menggunakan
/// email kampus yang dibentuk dari NIM: NIM@student.umrah.ac.id.
class MavoraAuthService {
  SupabaseClient get _client => MavoraSupabase.client;

  static String emailFromNim(String nim) =>
    '${nim.trim()}@student.umrah.ac.id';

  static bool isValidNim(String nim) =>
      RegExp(r'^\d{10}$').hasMatch(nim.trim());

  static bool isValidCampusEmail(String email, String nim) =>
      email.trim().toLowerCase() == emailFromNim(nim).toLowerCase();

  Future<Map<String, dynamic>> signInWithNim({
    required String nim,
    required String password,
  }) async {
    if (!isValidNim(nim)) {
      throw const MavoraAuthException('NIM harus terdiri dari 10 digit.');
    }

    final response = await _client.auth.signInWithPassword(
      email: emailFromNim(nim),
      password: password,
    );

    final user = response.user;
    if (user == null) {
      throw const MavoraAuthException('Login belum berhasil. Silakan coba lagi.');
    }

    final profile = await getStudentProfile(user.id);
    if (profile == null) {
      await _client.auth.signOut();
      throw const MavoraAuthException(
        'Data mahasiswa belum ditemukan. Hubungi pengelola Mavora.',
      );
    }

    final status = (profile['status'] ?? '').toString();
    if (status != 'aktif') {
      await _client.auth.signOut();
      throw MavoraAuthException(
        status == 'menunggu_verifikasi'
            ? 'Akun belum aktif. Silakan verifikasi email kampus terlebih dahulu.'
            : 'Akun Mavora tidak aktif. Hubungi pengelola aplikasi.',
      );
    }

    return profile;
  }

  /// Mengembalikan true jika pengguna langsung mendapatkan sesi aktif.
  /// Jika email confirmation diwajibkan, mengembalikan false agar UI meminta
  /// pengguna memeriksa email kampus.
  Future<bool> signUp({
    required String nama,
    required String nim,
    required String email,
    required String password,
  }) async {
    final normalizedNim = nim.trim();
    final normalizedEmail = email.trim().toLowerCase();

    if (!isValidNim(normalizedNim)) {
      throw const MavoraAuthException('NIM harus terdiri dari 10 digit.');
    }
    if (!isValidCampusEmail(normalizedEmail, normalizedNim)) {
      throw MavoraAuthException(
        'Email harus menggunakan format ${emailFromNim(normalizedNim)}.',
      );
    }
    if (nama.trim().isEmpty || nama.trim().length > 100) {
      throw const MavoraAuthException(
        'Nama wajib diisi dan maksimal 100 karakter.',
      );
    }
    if (password.length < 6) {
      throw const MavoraAuthException('Password minimal 6 karakter.');
    }

    final response = await _client.auth.signUp(
      email: normalizedEmail,
      password: password,
      data: {
        'nim': normalizedNim,
        'nama': nama.trim(),
      },
      emailRedirectTo: MavoraSupabaseConfig.authRedirectUrl,
    );

    if (response.user == null) {
      throw const MavoraAuthException(
        'Pendaftaran belum berhasil. Silakan periksa kembali data.',
      );
    }

    // Trigger on_auth_user_created_mavora membuat baris mahasiswa dan profil.
    // Jika konfirmasi email aktif, status mahasiswa akan tetap menunggu sampai
    // email dikonfirmasi melalui Supabase Auth.
    if (response.session == null) return false;

    final profile = await getStudentProfile(response.user!.id);
    if (profile != null && profile['status'] == 'aktif') return true;

    await _client.auth.signOut();
    return false;
  }

  /// Memeriksa hak Super Admin melalui RPC backend.
  /// Tidak menggunakan NIM/email hardcoded di aplikasi Flutter.
  Future<bool> isCurrentUserSuperAdmin() async {
    if (_client.auth.currentUser == null) return false;

    final result = await _client.rpc('mavora_is_super_admin');
    if (result is bool) return result;

    throw const MavoraAuthException(
      'Respons pemeriksaan hak admin dari server tidak valid.',
    );
  }

  Future<Map<String, dynamic>?> getStudentProfile(String userId) async {
    final result = await _client
        .from('mahasiswa')
        .select('id, nim, nama, email, nomor_whatsapp, status')
        .eq('id', userId)
        .maybeSingle();

    return result;
  }

  Future<Map<String, dynamic>?> getCurrentActiveStudent() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profile = await getStudentProfile(user.id);
    if (profile == null || profile['status'] != 'aktif') return null;
    return profile;
  }

  /// Mengirim tautan pemulihan password ke email kampus.
  /// Supabase akan mengarahkan tautan kembali ke aplikasi melalui deep link
  /// dan mengeluarkan AuthChangeEvent.passwordRecovery.
  Future<void> sendPasswordResetLink(String email) async {
    await _client.auth.resetPasswordForEmail(
      email.trim().toLowerCase(),
      redirectTo: MavoraSupabaseConfig.authRedirectUrl,
    );
  }

  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(
      UserAttributes(password: password),
    );
    await _client.auth.signOut();
  }

  Future<void> signOut() async {
    if (!MavoraSupabase.initialized) return;
    await _client.auth.signOut();
  }
}
