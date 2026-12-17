-- Snapshot 20 fungsi aplikasi pada schema public/private.
-- Definisi diambil melalui pg_get_functiondef pada database live.

CREATE SCHEMA IF NOT EXISTS private;

CREATE OR REPLACE FUNCTION private.akun_aktif()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO ''
AS $function$
    select exists (
        select 1
        from public.mahasiswa m
        where m.id = auth.uid()
          and m.status = 'aktif'
    );
$function$;
COMMENT ON FUNCTION private.akun_aktif() IS 'Memeriksa apakah akun mahasiswa yang sedang login memiliki status aktif. Digunakan oleh banyak policy RLS dan fungsi server.';

CREATE OR REPLACE FUNCTION private.mahasiswa_aktif(p_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO ''
AS $function$
    select exists (
        select 1
        from public.mahasiswa m
        where m.id = p_id
          and m.status = 'aktif'
    );
$function$;
COMMENT ON FUNCTION private.mahasiswa_aktif(uuid) IS 'Memeriksa apakah ID mahasiswa yang diberikan memiliki status akun aktif. Digunakan pada policy pembacaan data katalog dan profil.';

CREATE OR REPLACE FUNCTION private.tolak_jika_mengandung_kata_terlarang(p_text text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_word text;
    v_pattern text;
BEGIN
    IF p_text IS NULL OR pg_catalog.btrim(p_text) = '' THEN
        RETURN;
    END IF;

    FOR v_word IN
        SELECT lower(pg_catalog.btrim(k.kata))
        FROM public.kata_terlarang AS k
        WHERE k.status = 'aktif'
          AND pg_catalog.btrim(k.kata) <> ''
          AND k.kata ~ '^[[:alnum:] ]+$'
        ORDER BY pg_catalog.char_length(k.kata) DESC
    LOOP
        v_pattern := '(^|[^[:alnum:]_])'
            || pg_catalog.regexp_replace(v_word, '[[:space:]]+', '[[:space:]]+', 'g')
            || '($|[^[:alnum:]_])';

        IF p_text ~* v_pattern THEN
            RAISE EXCEPTION USING
                ERRCODE = '22023',
                MESSAGE = 'Kiriman ditolak karena mengandung kata atau frasa yang dilarang. Hapus bagian tersebut sebelum mengirim ulang.';
        END IF;
    END LOOP;
END;
$function$;

CREATE OR REPLACE FUNCTION public.arsipkan_produk_milik_sendiri(p_id_produk uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user uuid := auth.uid();
    v_jumlah integer;
BEGIN
    IF v_user IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    UPDATE public.produk
       SET status_produk = 'nonaktif',
           diperbarui_pada = pg_catalog.now()
     WHERE id_produk = p_id_produk
       AND id_mahasiswa = v_user;

    GET DIAGNOSTICS v_jumlah = ROW_COUNT;
    RETURN v_jumlah = 1;
END;
$function$;
COMMENT ON FUNCTION public.arsipkan_produk_milik_sendiri(uuid) IS 'Mengarsipkan produk milik mahasiswa dengan mengubah status menjadi nonaktif. Baris produk tidak dihapus agar riwayat pesanan dan percakapan tetap utuh.';

CREATE OR REPLACE FUNCTION public.atur_hapus_pesan_sendiri()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR NOT private.akun_aktif() THEN
    RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
  END IF;

  IF auth.uid() = OLD.id_pengirim THEN
    IF OLD.dihapus_pada IS NOT NULL THEN
      RAISE EXCEPTION 'Pesan sudah dihapus.';
    END IF;

    IF NEW.dihapus_pada IS NULL THEN
      RAISE EXCEPTION 'Pengirim hanya dapat mengubah pesan melalui penghapusan.';
    END IF;

    NEW.dihapus_pada := pg_catalog.now();
    NEW.isi_pesan := 'Pesan telah dihapus';
  ELSE
    IF NEW.isi_pesan IS DISTINCT FROM OLD.isi_pesan
       OR NEW.dihapus_pada IS DISTINCT FROM OLD.dihapus_pada THEN
      RAISE EXCEPTION 'Peserta lain hanya dapat menandai pesan sebagai dibaca.';
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;
COMMENT ON FUNCTION public.atur_hapus_pesan_sendiri() IS 'Membatasi soft delete kepada pengirim sendiri; mengisi waktu penghapusan dari basis data dan mengganti isi dengan penanda. Peserta lain hanya dapat menandai pesan sebagai dibaca.';

CREATE OR REPLACE FUNCTION public.get_mavora_social_counts()
RETURNS TABLE(jumlah_pengikut bigint, jumlah_mengikuti bigint)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO ''
AS $function$
    SELECT
        CASE
            WHEN auth.uid() IS NOT NULL AND private.akun_aktif() THEN
                (
                    SELECT count(*)
                    FROM public.pengikut_toko AS pt
                    JOIN public.toko AS t ON t.id_toko = pt.id_toko
                    WHERE t.id_mahasiswa = auth.uid()
                )
            ELSE 0
        END::bigint,
        CASE
            WHEN auth.uid() IS NOT NULL AND private.akun_aktif() THEN
                (
                    SELECT count(*)
                    FROM public.pengikut_toko AS pt
                    WHERE pt.id_mahasiswa = auth.uid()
                )
            ELSE 0
        END::bigint;
$function$;
COMMENT ON FUNCTION public.get_mavora_social_counts() IS 'Mengembalikan jumlah pengikut toko milik mahasiswa dan jumlah toko yang diikuti mahasiswa yang sedang masuk.';

CREATE OR REPLACE FUNCTION public.handle_auth_email_confirmation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    IF old.email_confirmed_at IS NULL
       AND new.email_confirmed_at IS NOT NULL THEN
        UPDATE public.mahasiswa
        SET status = 'aktif',
            email_terverifikasi_pada = new.email_confirmed_at
        WHERE id = new.id;
    END IF;

    RETURN new;
END;
$function$;
COMMENT ON FUNCTION public.handle_auth_email_confirmation() IS 'Fungsi pemicu yang mengaktifkan data mahasiswa ketika email pada akun Auth berhasil dikonfirmasi.';

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_nim text;
    v_nama text;
    v_email text;
BEGIN
    v_nim := nullif(trim(new.raw_user_meta_data ->> 'nim'), '');
    v_nama := nullif(trim(new.raw_user_meta_data ->> 'nama'), '');
    v_email := lower(coalesce(new.email, ''));

    IF v_nim IS NULL OR v_nama IS NULL THEN
        RAISE EXCEPTION 'Metadata pendaftaran harus berisi NIM dan nama.';
    END IF;

    IF v_nim !~ '^[0-9]{10}$' THEN
        RAISE EXCEPTION 'NIM harus 10 digit.';
    END IF;

    IF v_email <> lower(v_nim || '@student.umrah.ac.id') THEN
        RAISE EXCEPTION 'Email harus menggunakan format NIM@student.umrah.ac.id.';
    END IF;

    INSERT INTO public.mahasiswa (
        id, nim, nama, email, nomor_whatsapp,
        status, email_terverifikasi_pada
    )
    VALUES (
        new.id,
        v_nim,
        v_nama,
        v_email,
        nullif(trim(new.raw_user_meta_data ->> 'nomor_whatsapp'), ''),
        CASE
            WHEN new.email_confirmed_at IS NOT NULL THEN 'aktif'
            ELSE 'menunggu_verifikasi'
        END,
        new.email_confirmed_at
    );

    INSERT INTO public.profil_pengguna (
        id_mahasiswa, nama_tampilan, username
    )
    VALUES (
        new.id, v_nama, '@mhs_' || v_nim
    );

    RETURN new;
END;
$function$;
COMMENT ON FUNCTION public.handle_new_auth_user() IS 'Fungsi pemicu pendaftaran Auth yang memvalidasi metadata NIM, nama, dan email kampus, lalu membuat data mahasiswa serta profil pengguna.';

CREATE OR REPLACE FUNCTION public.handle_new_mavora_message()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
declare
    v_recipient uuid;
    v_product uuid;
    v_sender_name text;
begin
    select
        case
            when c.id_pembeli = new.id_pengirim then c.id_penjual
            else c.id_pembeli
        end,
        c.id_produk,
        coalesce(pp.nama_tampilan, m.nama, 'Mahasiswa MAVORA')
    into v_recipient, v_product, v_sender_name
    from public.percakapan as c
    join public.mahasiswa as m on m.id = new.id_pengirim
    left join public.profil_pengguna as pp on pp.id_mahasiswa = m.id
    where c.id_percakapan = new.id_percakapan
      and (c.id_pembeli = new.id_pengirim or c.id_penjual = new.id_pengirim);

    if v_recipient is null then
        raise exception 'Pengirim bukan peserta percakapan.';
    end if;

    update public.percakapan
       set pesan_terakhir = new.isi_pesan,
           pesan_terakhir_pada = new.dibuat_pada,
           diperbarui_pada = new.dibuat_pada
     where id_percakapan = new.id_percakapan;

    insert into public.notifikasi (
        id_mahasiswa, jenis, judul, isi, data
    ) values (
        v_recipient,
        'pesan_baru',
        'Pesan baru dari ' || v_sender_name,
        left(new.isi_pesan, 180),
        jsonb_build_object(
            'id_percakapan', new.id_percakapan,
            'id_produk', v_product,
            'id_pesan', new.id_pesan
        )
    );

    return new;
end;
$function$;
COMMENT ON FUNCTION public.handle_new_mavora_message() IS 'Fungsi pemicu setelah pesan baru yang memvalidasi keanggotaan pengirim pada percakapan, memperbarui ringkasan percakapan, dan membuat notifikasi kepada peserta lain. Terpasang pada tabel pesan.';

CREATE OR REPLACE FUNCTION public.increment_mavora_product_view(p_id_produk uuid)
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_total bigint;
BEGIN
    IF auth.uid() IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    UPDATE public.produk
       SET jumlah_dilihat = jumlah_dilihat + 1
     WHERE id_produk = p_id_produk
       AND id_mahasiswa <> auth.uid()
       AND status_produk = 'tersedia'
    RETURNING jumlah_dilihat INTO v_total;

    RETURN coalesce(v_total, 0);
END;
$function$;
COMMENT ON FUNCTION public.increment_mavora_product_view(uuid) IS 'RPC untuk menambah jumlah tampilan produk tersedia yang bukan milik pengguna yang sedang login.';

CREATE OR REPLACE FUNCTION public.mavora_adjust_product_stock(p_id_produk uuid, p_perubahan integer, p_catatan text DEFAULT NULL::text)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user uuid := auth.uid();
    v_owner uuid;
    v_before integer;
    v_after integer;
    v_kind text;
BEGIN
    IF v_user IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;
    IF p_perubahan IS NULL OR p_perubahan = 0 THEN
        RAISE EXCEPTION 'Perubahan stok tidak boleh nol.';
    END IF;
    IF p_catatan IS NOT NULL AND char_length(p_catatan) > 500 THEN
        RAISE EXCEPTION 'Catatan maksimal 500 karakter.';
    END IF;

    SELECT p.id_mahasiswa, p.stok
      INTO v_owner, v_before
      FROM public.produk p
     WHERE p.id_produk = p_id_produk
     FOR UPDATE;

    IF NOT FOUND OR v_owner <> v_user THEN
        RAISE EXCEPTION 'Produk tidak ditemukan atau bukan milikmu.';
    END IF;

    v_after := v_before + p_perubahan;
    IF v_after < 0 THEN
        RAISE EXCEPTION 'Stok tidak boleh kurang dari nol.';
    END IF;

    UPDATE public.produk
       SET stok = v_after,
           status_produk = CASE
               WHEN v_after = 0 THEN 'terjual'
               WHEN v_before = 0 AND v_after > 0 AND status_produk = 'terjual'
                   THEN 'tersedia'
               ELSE status_produk
           END,
           diperbarui_pada = pg_catalog.now()
     WHERE id_produk = p_id_produk;

    v_kind := CASE WHEN p_perubahan > 0 THEN 'penambahan' ELSE 'penyesuaian' END;

    INSERT INTO public.riwayat_stok (
        id_produk, id_mahasiswa, jenis_perubahan, jumlah_perubahan,
        stok_sebelum, stok_sesudah, catatan
    )
    VALUES (
        p_id_produk, v_user, v_kind, p_perubahan,
        v_before, v_after, nullif(pg_catalog.btrim(coalesce(p_catatan, '')), '')
    );

    RETURN v_after;
END;
$function$;
COMMENT ON FUNCTION public.mavora_adjust_product_stock(uuid, integer, text) IS 'RPC untuk mengubah stok produk milik pengguna yang sedang login, menjaga stok tidak negatif, memperbarui status produk bila diperlukan, dan mencatat riwayat stok.';

CREATE OR REPLACE FUNCTION public.mavora_create_product(
    p_id_kategori uuid,
    p_nama_produk text,
    p_deskripsi text,
    p_harga numeric,
    p_stok integer,
    p_kondisi text,
    p_lokasi_cod text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user uuid := auth.uid();
    v_name text;
    v_description text;
    v_id uuid;
BEGIN
    IF v_user IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    IF p_harga IS NULL OR p_harga < 1000 THEN
        RAISE EXCEPTION 'Harga produk minimal Rp1.000.';
    END IF;

    IF p_stok IS NULL OR p_stok <= 0 THEN
        RAISE EXCEPTION 'Stok awal harus lebih dari nol.';
    END IF;

    IF p_kondisi NOT IN ('baru','bekas','bekas_seperti_baru','bekas_kondisi_baik','bekas_mulus','tidak_memiliki_kondisi') THEN
        RAISE EXCEPTION 'Kondisi produk tidak valid.';
    END IF;

    IF p_lokasi_cod NOT IN ('dompak','senggarang','dirumah') THEN
        RAISE EXCEPTION 'Lokasi COD tidak valid.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.kategori AS k
        WHERE k.id_kategori = p_id_kategori
          AND k.status = 'aktif'
    ) THEN
        RAISE EXCEPTION 'Kategori produk tidak tersedia.';
    END IF;

    v_name := pg_catalog.btrim(coalesce(p_nama_produk, ''));
    v_description := pg_catalog.btrim(coalesce(p_deskripsi, ''));

    PERFORM private.tolak_jika_mengandung_kata_terlarang(v_name);
    PERFORM private.tolak_jika_mengandung_kata_terlarang(v_description);

    IF v_name = '' THEN
        RAISE EXCEPTION 'Nama produk wajib diisi.';
    END IF;

    IF v_description = '' OR pg_catalog.char_length(v_description) > 1000 THEN
        RAISE EXCEPTION 'Deskripsi produk wajib diisi dan maksimal 1.000 karakter.';
    END IF;

    INSERT INTO public.produk (
        id_mahasiswa, id_kategori, nama_produk, deskripsi, harga, stok,
        kondisi, lokasi_cod, status_produk
    )
    VALUES (
        v_user, p_id_kategori, v_name, v_description, p_harga, p_stok,
        p_kondisi, p_lokasi_cod, 'tersedia'
    )
    RETURNING id_produk INTO v_id;

    RETURN v_id;
END;
$function$;
COMMENT ON FUNCTION public.mavora_create_product(uuid, text, text, numeric, integer, text, text) IS 'RPC alternatif untuk membuat produk setelah memeriksa akun, kategori, harga, stok, kondisi, lokasi, serta menolak kata terlarang.';

CREATE OR REPLACE FUNCTION public.mavora_filter_product_forbidden_words()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    PERFORM private.tolak_jika_mengandung_kata_terlarang(NEW.nama_produk);
    PERFORM private.tolak_jika_mengandung_kata_terlarang(NEW.deskripsi);
    RETURN NEW;
END;
$function$;
COMMENT ON FUNCTION public.mavora_filter_product_forbidden_words() IS 'Fungsi pemicu yang menolak penyimpanan produk jika nama atau deskripsi mengandung kata terlarang.';

CREATE OR REPLACE FUNCTION public.mavora_set_product_status(p_id_produk uuid, p_status text)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user uuid := auth.uid();
    v_pemilik uuid;
    v_stok_sebelum integer;
BEGIN
    IF v_user IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    IF p_status IS NULL OR p_status NOT IN ('tersedia', 'terjual', 'nonaktif') THEN
        RAISE EXCEPTION 'Status produk tidak valid.';
    END IF;

    SELECT p.id_mahasiswa, p.stok
      INTO v_pemilik, v_stok_sebelum
      FROM public.produk AS p
     WHERE p.id_produk = p_id_produk
     FOR UPDATE;

    IF NOT FOUND OR v_pemilik IS DISTINCT FROM v_user THEN
        RAISE EXCEPTION 'Produk tidak ditemukan atau bukan milikmu.';
    END IF;

    IF p_status = 'tersedia' AND v_stok_sebelum <= 0 THEN
        RAISE EXCEPTION 'Produk tidak dapat diaktifkan karena stok masih kosong.';
    END IF;

    IF p_status = 'terjual' AND v_stok_sebelum > 0 THEN
        UPDATE public.produk
           SET stok = 0,
               status_produk = 'terjual',
               diperbarui_pada = pg_catalog.now()
         WHERE id_produk = p_id_produk
           AND id_mahasiswa = v_user;

        INSERT INTO public.riwayat_stok (
            id_produk,
            id_mahasiswa,
            jenis_perubahan,
            jumlah_perubahan,
            stok_sebelum,
            stok_sesudah,
            catatan
        )
        VALUES (
            p_id_produk,
            v_user,
            'penyesuaian',
            -v_stok_sebelum,
            v_stok_sebelum,
            0,
            'Produk ditandai terjual dari pengelolaan produk.'
        );
    ELSE
        UPDATE public.produk
           SET status_produk = p_status,
               diperbarui_pada = pg_catalog.now()
         WHERE id_produk = p_id_produk
           AND id_mahasiswa = v_user;
    END IF;

    RETURN TRUE;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mavora_update_product_details(p_id_produk uuid, p_id_kategori uuid, p_nama_produk text, p_deskripsi text, p_harga numeric, p_kondisi text, p_lokasi_cod text)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user uuid := auth.uid();
    v_pemilik uuid;
    v_nama text;
    v_deskripsi text;
BEGIN
    IF v_user IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    SELECT p.id_mahasiswa
      INTO v_pemilik
      FROM public.produk AS p
     WHERE p.id_produk = p_id_produk
     FOR UPDATE;

    IF NOT FOUND OR v_pemilik IS DISTINCT FROM v_user THEN
        RAISE EXCEPTION 'Produk tidak ditemukan atau bukan milikmu.';
    END IF;

    IF p_harga IS NULL OR p_harga < 1000 THEN
        RAISE EXCEPTION 'Harga produk minimal Rp1.000.';
    END IF;

    IF p_kondisi IS NULL OR p_kondisi NOT IN (
        'baru', 'bekas', 'bekas_seperti_baru',
        'bekas_kondisi_baik', 'bekas_mulus', 'tidak_memiliki_kondisi'
    ) THEN
        RAISE EXCEPTION 'Kondisi produk tidak valid.';
    END IF;

    IF p_lokasi_cod IS NULL OR p_lokasi_cod NOT IN (
        'dompak', 'senggarang', 'dirumah'
    ) THEN
        RAISE EXCEPTION 'Lokasi COD tidak valid.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
          FROM public.kategori AS k
         WHERE k.id_kategori = p_id_kategori
           AND k.status = 'aktif'
    ) THEN
        RAISE EXCEPTION 'Kategori produk tidak tersedia.';
    END IF;

    v_nama := pg_catalog.btrim(coalesce(p_nama_produk, ''));
    v_deskripsi := pg_catalog.btrim(coalesce(p_deskripsi, ''));

    IF v_nama = '' THEN
        RAISE EXCEPTION 'Nama produk wajib diisi.';
    END IF;

    IF v_deskripsi = '' OR pg_catalog.char_length(v_deskripsi) > 1000 THEN
        RAISE EXCEPTION 'Deskripsi produk wajib diisi dan maksimal 1.000 karakter.';
    END IF;

    PERFORM private.tolak_jika_mengandung_kata_terlarang(v_nama);
    PERFORM private.tolak_jika_mengandung_kata_terlarang(v_deskripsi);

    UPDATE public.produk
       SET id_kategori = p_id_kategori,
           nama_produk = v_nama,
           deskripsi = v_deskripsi,
           harga = p_harga,
           kondisi = p_kondisi,
           lokasi_cod = p_lokasi_cod,
           diperbarui_pada = pg_catalog.now()
     WHERE id_produk = p_id_produk
       AND id_mahasiswa = v_user;

    RETURN TRUE;
END;
$function$;

CREATE OR REPLACE FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_pesan_terakhir text;
  v_waktu_terakhir timestamptz;
BEGIN
  IF OLD.dihapus_pada IS NULL AND NEW.dihapus_pada IS NOT NULL THEN
    SELECT m.isi_pesan, m.dibuat_pada
      INTO v_pesan_terakhir, v_waktu_terakhir
      FROM public.pesan m
     WHERE m.id_percakapan = NEW.id_percakapan
       AND m.dihapus_pada IS NULL
     ORDER BY m.dibuat_pada DESC, m.id_pesan DESC
     LIMIT 1;

    UPDATE public.percakapan
       SET pesan_terakhir = COALESCE(v_pesan_terakhir, 'Pesan telah dihapus'),
           pesan_terakhir_pada = COALESCE(v_waktu_terakhir, NEW.dibuat_pada),
           diperbarui_pada = pg_catalog.now()
     WHERE id_percakapan = NEW.id_percakapan;

    UPDATE public.notifikasi
       SET isi = 'Pesan telah dihapus'
     WHERE jenis = 'pesan_baru'
       AND data->>'id_pesan' = NEW.id_pesan::text;
  END IF;

  RETURN NEW;
END;
$function$;
COMMENT ON FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus() IS 'Memperbarui ringkasan percakapan dan mengganti isi notifikasi terkait setelah pesan dihapus secara lunak.';

CREATE OR REPLACE FUNCTION public.rls_auto_enable()
RETURNS event_trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog'
AS $function$
DECLARE
    cmd record;
    v_nama_tabel name;
BEGIN
    FOR cmd IN
        SELECT *
        FROM pg_catalog.pg_event_trigger_ddl_commands()
        WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
          AND object_type IN ('table', 'partitioned table')
    LOOP
        IF cmd.schema_name = 'public' THEN
            SELECT c.relname
              INTO v_nama_tabel
              FROM pg_catalog.pg_class AS c
             WHERE c.oid = cmd.objid
               AND c.relkind IN ('r', 'p');

            IF v_nama_tabel IS NULL THEN
                RAISE EXCEPTION
                    'Gagal menemukan tabel public untuk objek DDL: % (OID: %)',
                    cmd.object_identity, cmd.objid;
            END IF;

            EXECUTE pg_catalog.format(
                'ALTER TABLE %I.%I ENABLE ROW LEVEL SECURITY',
                cmd.schema_name,
                v_nama_tabel
            );

            RAISE LOG 'rls_auto_enable: RLS aktif pada %.%',
                cmd.schema_name, v_nama_tabel;
        ELSE
            RAISE LOG 'rls_auto_enable: melewati objek % pada schema %',
                cmd.object_identity, cmd.schema_name;
        END IF;
    END LOOP;
END;
$function$;
COMMENT ON FUNCTION public.rls_auto_enable() IS 'Fungsi pemicu peristiwa DDL yang otomatis mengaktifkan RLS pada tabel baru di skema public. Terpasang sebagai event trigger ensure_rls.';

CREATE OR REPLACE FUNCTION public.saring_kata_terlarang_pesan()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    IF auth.uid() IS NULL OR NOT private.akun_aktif() THEN
        RAISE EXCEPTION 'Sesi mahasiswa aktif diperlukan.';
    END IF;

    PERFORM private.tolak_jika_mengandung_kata_terlarang(NEW.isi_pesan);
    NEW.dihapus_pada := NULL;
    RETURN NEW;
END;
$function$;
COMMENT ON FUNCTION public.saring_kata_terlarang_pesan() IS 'Mengecek pesan baru terhadap kamus kata terlarang dan menolak penyimpanan pesan yang mengandung kata terlarang.';

CREATE OR REPLACE FUNCTION public.set_diperbarui_pada()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
begin
    new.diperbarui_pada := pg_catalog.now();
    return new;
end;
$function$;
COMMENT ON FUNCTION public.set_diperbarui_pada() IS 'Fungsi pemicu yang mengisi kolom diperbarui_pada dengan waktu saat ini sebelum baris diperbarui. Digunakan oleh beberapa tabel.';

CREATE OR REPLACE FUNCTION public.sync_profile_display_name()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    UPDATE public.profil_pengguna
    SET nama_tampilan = new.nama
    WHERE id_mahasiswa = new.id;

    RETURN new;
END;
$function$;
COMMENT ON FUNCTION public.sync_profile_display_name() IS 'Fungsi pemicu yang menyinkronkan nama mahasiswa ke kolom nama_tampilan pada profil pengguna setelah nama mahasiswa berubah.';

-- ============================================================
-- ACL fungsi yang teramati pada project live.
-- ============================================================
REVOKE ALL ON FUNCTION private.akun_aktif() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.akun_aktif() TO authenticated, service_role;
REVOKE ALL ON FUNCTION private.mahasiswa_aktif(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.mahasiswa_aktif(uuid) TO authenticated, service_role;
REVOKE ALL ON FUNCTION private.tolak_jika_mengandung_kata_terlarang(text) FROM PUBLIC, anon, authenticated, service_role;

REVOKE ALL ON FUNCTION public.arsipkan_produk_milik_sendiri(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.arsipkan_produk_milik_sendiri(uuid) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.atur_hapus_pesan_sendiri() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.atur_hapus_pesan_sendiri() TO service_role;
REVOKE ALL ON FUNCTION public.get_mavora_social_counts() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mavora_social_counts() TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.handle_auth_email_confirmation() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.handle_auth_email_confirmation() TO service_role;
REVOKE ALL ON FUNCTION public.handle_new_auth_user() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.handle_new_auth_user() TO service_role;
REVOKE ALL ON FUNCTION public.handle_new_mavora_message() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.handle_new_mavora_message() TO service_role;
REVOKE ALL ON FUNCTION public.increment_mavora_product_view(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.increment_mavora_product_view(uuid) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.mavora_adjust_product_stock(uuid, integer, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mavora_adjust_product_stock(uuid, integer, text) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.mavora_create_product(uuid, text, text, numeric, integer, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mavora_create_product(uuid, text, text, numeric, integer, text, text) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.mavora_filter_product_forbidden_words() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mavora_filter_product_forbidden_words() TO service_role;
REVOKE ALL ON FUNCTION public.mavora_set_product_status(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mavora_set_product_status(uuid, text) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.mavora_update_product_details(uuid, uuid, text, text, numeric, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mavora_update_product_details(uuid, uuid, text, text, numeric, text, text) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus() TO service_role;
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.saring_kata_terlarang_pesan() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.saring_kata_terlarang_pesan() TO service_role;
REVOKE ALL ON FUNCTION public.set_diperbarui_pada() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.set_diperbarui_pada() TO service_role;
REVOKE ALL ON FUNCTION public.sync_profile_display_name() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sync_profile_display_name() TO service_role;
