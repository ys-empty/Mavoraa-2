
-- Koreksi deskripsi policy kategori agar tepat dengan ekspresi akses yang berlaku.
COMMENT ON POLICY kategori_baca_pengguna_dan_staf ON public.kategori IS
  'Mengizinkan mahasiswa aktif membaca kategori aktif dan admin membaca kategori apa pun.';

-- Dokumentasikan seluruh primary key, unique, foreign key, dan check constraint.
DO $blok$
DECLARE
  r record;
  v_komentar text;
  v_aturan_hapus text;
  v_kolom text;
  v_kolom_induk text;
BEGIN
  FOR r IN
    SELECT
      co.oid,
      co.conname,
      co.contype,
      c.relname AS nama_tabel,
      pc.relname AS tabel_induk,
      co.confdeltype,
      pg_get_constraintdef(co.oid,true) AS definisi
    FROM pg_constraint co
    JOIN pg_class c ON c.oid=co.conrelid
    JOIN pg_namespace n ON n.oid=c.relnamespace
    LEFT JOIN pg_class pc ON pc.oid=co.confrelid
    WHERE n.nspname='public'
      AND co.contype IN ('p','u','f','c')
    ORDER BY c.relname,co.conname
  LOOP
    SELECT string_agg(a.attname, ', ' ORDER BY x.ord)
      INTO v_kolom
      FROM unnest((SELECT conkey FROM pg_constraint WHERE oid=r.oid))
           WITH ORDINALITY AS x(attnum,ord)
      JOIN pg_attribute a
        ON a.attrelid=(SELECT conrelid FROM pg_constraint WHERE oid=r.oid)
       AND a.attnum=x.attnum;

    IF r.contype='p' THEN
      v_komentar := 'Kunci utama untuk menjamin identitas unik setiap baris. Kolom: ' || coalesce(v_kolom,'tidak diketahui') || '.';
    ELSIF r.contype='u' THEN
      v_komentar := 'Kendala unik untuk mencegah nilai duplikat pada kombinasi kolom: ' || coalesce(v_kolom,'tidak diketahui') || '.';
    ELSIF r.contype='f' THEN
      SELECT string_agg(a.attname, ', ' ORDER BY x.ord)
        INTO v_kolom_induk
        FROM unnest((SELECT confkey FROM pg_constraint WHERE oid=r.oid))
             WITH ORDINALITY AS x(attnum,ord)
        JOIN pg_attribute a
          ON a.attrelid=(SELECT confrelid FROM pg_constraint WHERE oid=r.oid)
         AND a.attnum=x.attnum;

      v_aturan_hapus := CASE r.confdeltype
        WHEN 'a' THEN 'NO ACTION'
        WHEN 'r' THEN 'RESTRICT'
        WHEN 'c' THEN 'CASCADE'
        WHEN 'n' THEN 'SET NULL'
        WHEN 'd' THEN 'SET DEFAULT'
        ELSE 'tidak diketahui'
      END;

      v_komentar := 'Relasi foreign key dari tabel ' || r.nama_tabel ||
        ' (' || coalesce(v_kolom,'kolom tidak diketahui') || ') ke tabel ' ||
        r.tabel_induk || ' (' || coalesce(v_kolom_induk,'kolom tidak diketahui') ||
        '). Aturan saat data induk dihapus: ' || v_aturan_hapus || '.';
    ELSIF r.contype='c' THEN
      v_komentar := 'Aturan validasi nilai pada kolom ' || coalesce(v_kolom,'tabel') ||
        '. Definisi validasi: ' || r.definisi || '.';
    END IF;

    EXECUTE format(
      'COMMENT ON CONSTRAINT %I ON public.%I IS %L',
      r.conname,r.nama_tabel,v_komentar
    );
  END LOOP;
END
$blok$;

-- Dokumentasi policy pada Supabase Storage.
COMMENT ON POLICY mavora_public_upload_owner ON storage.objects IS
  'Mengizinkan mahasiswa aktif mengunggah foto hanya ke direktori akun sendiri pada bucket mavora-public, termasuk direktori profil, toko, dan produk miliknya.';
COMMENT ON POLICY mavora_public_update_owner ON storage.objects IS
  'Mengizinkan pemilik berkas yang memiliki akun aktif memperbarui atau mengganti objek pada direktori akun sendiri di bucket mavora-public.';
COMMENT ON POLICY mavora_public_delete_owner ON storage.objects IS
  'Mengizinkan pemilik berkas yang memiliki akun aktif menghapus objek dari direktori akun sendiri di bucket mavora-public.';

-- Dokumentasi event trigger internal yang dibuat untuk memastikan RLS aktif.
COMMENT ON EVENT TRIGGER ensure_rls IS
  'Mengaktifkan Row Level Security secara otomatis pada tabel baru di skema public ketika perintah DDL membuat tabel.';
;
