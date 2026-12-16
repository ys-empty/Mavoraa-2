import 'package:supabase_flutter/supabase_flutter.dart';

/// Konfigurasi publik Supabase untuk aplikasi Flutter.
///
/// URL dan publishable key memang digunakan di client mobile. Jangan pernah
/// mengganti publishable key dengan secret/service_role key.
class MavoraSupabaseConfig {
  static const String projectUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wyafsalvhoxjaxdrvpbi.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_8Wbc7p2AQKDY0jZQJUvIpg_tsOR-gB8',
  );

  static const String authRedirectUrl = 'mavora://auth-callback';
}

class MavoraSupabase {
  MavoraSupabase._();

  static bool initialized = false;
  static Object? startupError;

  static Future<void> initialize() async {
    if (initialized) return;

    try {
      await Supabase.initialize(
        url: MavoraSupabaseConfig.projectUrl,
        publishableKey: MavoraSupabaseConfig.publishableKey,
      );
      initialized = true;
      startupError = null;
    } catch (error) {
      startupError = error;
      rethrow;
    }
  }

  static SupabaseClient get client {
    if (!initialized) {
      throw StateError(
        'Supabase belum siap. Periksa konfigurasi dan koneksi internet.',
      );
    }
    return Supabase.instance.client;
  }
}
