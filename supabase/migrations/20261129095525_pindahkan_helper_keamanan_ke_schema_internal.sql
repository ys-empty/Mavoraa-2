
-- Simpan helper otorisasi di schema internal yang tidak dipublikasikan melalui Data API.
CREATE SCHEMA IF NOT EXISTS private AUTHORIZATION postgres;
COMMENT ON SCHEMA private IS
  'Schema internal untuk fungsi bantuan keamanan dan pemeriksaan RLS; jangan tambahkan ke daftar schema yang diekspos melalui Supabase API.';

REVOKE ALL ON SCHEMA private FROM PUBLIC;
REVOKE ALL ON SCHEMA private FROM anon;
GRANT USAGE ON SCHEMA private TO authenticated, service_role;

-- Pindahkan helper yang hanya diperlukan oleh policy, Storage, dan fungsi internal.
ALTER FUNCTION public.akun_aktif() SET SCHEMA private;
ALTER FUNCTION public.is_admin() SET SCHEMA private;
ALTER FUNCTION public.is_staff() SET SCHEMA private;
ALTER FUNCTION public.mahasiswa_aktif(uuid) SET SCHEMA private;

-- Pastikan hak eksekusi hanya tersedia bagi role yang digunakan oleh policy internal.
REVOKE EXECUTE ON FUNCTION private.akun_aktif() FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION private.is_admin() FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION private.is_staff() FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION private.mahasiswa_aktif(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.akun_aktif() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION private.is_admin() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION private.is_staff() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION private.mahasiswa_aktif(uuid) TO authenticated, service_role;

-- Perbarui referensi di source function karena body PL/pgSQL menyimpan nama fungsi sebagai teks.
DO $migration$
DECLARE
  f record;
  v_definition text;
BEGIN
  FOR f IN
    SELECT p.oid
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND (
        p.prosrc ILIKE '%public.akun_aktif(%'
        OR p.prosrc ILIKE '%public.is_admin(%'
        OR p.prosrc ILIKE '%public.is_staff(%'
        OR p.prosrc ILIKE '%public.mahasiswa_aktif(%'
      )
  LOOP
    v_definition := pg_get_functiondef(f.oid);
    v_definition := replace(v_definition, 'public.akun_aktif(', 'private.akun_aktif(');
    v_definition := replace(v_definition, 'public.is_admin(', 'private.is_admin(');
    v_definition := replace(v_definition, 'public.is_staff(', 'private.is_staff(');
    v_definition := replace(v_definition, 'public.mahasiswa_aktif(', 'private.mahasiswa_aktif(');
    EXECUTE v_definition;
  END LOOP;
END;
$migration$;
;
