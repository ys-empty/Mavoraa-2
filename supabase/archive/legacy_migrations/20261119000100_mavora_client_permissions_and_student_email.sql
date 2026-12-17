-- Mavora: penyelarasan domain email, hak akses, dan trigger Data API untuk Flutter.
-- RLS/policies yang sudah ada tetap aktif; GRANT ini tidak melewati RLS.

begin;

-- Pastikan trigger signup menggunakan domain email mahasiswa terbaru.
-- Trigger on_auth_user_created_mavora tetap terpasang pada auth.users.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_nim text;
    v_nama text;
    v_prodi text;
    v_email text;
begin
    v_nim := nullif(trim(new.raw_user_meta_data ->> 'nim'), '');
    v_nama := nullif(trim(new.raw_user_meta_data ->> 'nama'), '');
    v_prodi := nullif(trim(new.raw_user_meta_data ->> 'prodi'), '');
    v_email := lower(coalesce(new.email, ''));

    if v_nim is null or v_nama is null then
        raise exception 'Metadata pendaftaran harus berisi NIM dan nama.';
    end if;

    if v_nim !~ '^[0-9]{10}$' then
        raise exception 'NIM harus 10 digit.';
    end if;

    if v_email <> lower(v_nim || '@student.umrah.ac.id') then
        raise exception 'Email harus menggunakan format NIM@student.umrah.ac.id.';
    end if;

    insert into public.mahasiswa (
        id, nim, nama, email, prodi, nomor_whatsapp,
        status, email_terverifikasi_pada
    )
    values (
        new.id,
        v_nim,
        v_nama,
        v_email,
        v_prodi,
        nullif(trim(new.raw_user_meta_data ->> 'nomor_whatsapp'), ''),
        case
            when new.email_confirmed_at is not null then 'aktif'
            else 'menunggu_verifikasi'
        end,
        new.email_confirmed_at
    );

    insert into public.profil_pengguna (
        id_mahasiswa, nama_tampilan, username
    )
    values (
        new.id, v_nama, '@mhs_' || v_nim
    );

    return new;
end;
$function$;

-- Kode Flutter terbaru memakai NIM@student.umrah.ac.id.
-- Tidak ada baris mahasiswa pada saat audit sehingga perubahan constraint
-- tidak memerlukan migrasi data akun yang sudah ada.
alter table public.mahasiswa
  drop constraint if exists cek_email_sesuai_nim;

alter table public.mahasiswa
  add constraint cek_email_sesuai_nim
  check (lower(email) = (lower(nim) || '@student.umrah.ac.id'));

-- Profil pribadi.
grant update (nama, nomor_whatsapp, diperbarui_pada) on public.mahasiswa to authenticated;
grant update (username, nama_tampilan, bio, foto_profil_path, diperbarui_pada)
  on public.profil_pengguna to authenticated;

-- Toko dan produk milik mahasiswa. Policy RLS toko_insert_own,
-- toko_update_own, produk_insert_own, dan produk_update_own tetap membatasi
-- baris yang boleh ditulis oleh pengguna yang sedang login.
grant insert (
  id_mahasiswa, nama_toko, bio, nomor_whatsapp, alamat,
  latitude, longitude, foto_toko_path
) on public.toko to authenticated;
grant update (
  nama_toko, bio, nomor_whatsapp, alamat,
  latitude, longitude, foto_toko_path, diperbarui_pada
) on public.toko to authenticated;

grant insert (
  id_mahasiswa, id_kategori, nama_produk, deskripsi,
  harga, stok, kondisi, lokasi_cod
) on public.produk to authenticated;
grant update (
  id_kategori, nama_produk, deskripsi, harga,
  kondisi, lokasi_cod, status_produk, diperbarui_pada
) on public.produk to authenticated;

-- Status baca untuk pesan dan notifikasi.
grant update (dibaca_pada) on public.pesan to authenticated;
grant update (dibaca_pada) on public.notifikasi to authenticated;

-- Izinkan pengguna memperbarui penilaian aplikasi yang pernah dikirim.
grant update (rating, diperbarui_pada) on public.ulasan_aplikasi to authenticated;

-- Pesan baru memperbarui ringkasan percakapan dan membuat notifikasi untuk
-- peserta lainnya. Kode client tidak diberi izin INSERT pada tabel notifikasi.
create or replace function public.handle_new_mavora_message()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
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

revoke all on function public.handle_new_mavora_message() from public, anon, authenticated;
drop trigger if exists trg_handle_new_mavora_message on public.pesan;
create trigger trg_handle_new_mavora_message
after insert on public.pesan
for each row execute function public.handle_new_mavora_message();


-- Perubahan moderasi produk memberi kabar kepada pemilik produk.
create or replace function public.notify_mavora_product_moderation()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
    if old.status_moderasi is not distinct from new.status_moderasi then
        return new;
    end if;

    if new.status_moderasi not in ('disetujui', 'ditolak') then
        return new;
    end if;

    insert into public.notifikasi (
        id_mahasiswa, jenis, judul, isi, data
    ) values (
        new.id_mahasiswa,
        case when new.status_moderasi = 'disetujui'
            then 'produk_disetujui' else 'produk_ditolak' end,
        case when new.status_moderasi = 'disetujui'
            then 'Produk disetujui' else 'Produk ditolak' end,
        case when new.status_moderasi = 'disetujui'
            then 'Produk "' || new.nama_produk || '" sudah tampil di katalog MAVORA.'
            else 'Produk "' || new.nama_produk || '" belum dapat ditampilkan. ' || coalesce(new.catatan_moderasi, 'Periksa kembali ketentuan produk.') end,
        jsonb_build_object(
            'id_produk', new.id_produk,
            'status_moderasi', new.status_moderasi
        )
    );

    return new;
end;
$function$;

revoke all on function public.notify_mavora_product_moderation() from public, anon, authenticated;
drop trigger if exists trg_notify_mavora_product_moderation on public.produk;
create trigger trg_notify_mavora_product_moderation
after update of status_moderasi on public.produk
for each row execute function public.notify_mavora_product_moderation();

-- Perubahan status laporan dikirim hanya kepada mahasiswa yang mengirim laporan.
create or replace function public.notify_mavora_report_status()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
    if old.status is not distinct from new.status then
        return new;
    end if;

    insert into public.notifikasi (
        id_mahasiswa, jenis, judul, isi, data
    ) values (
        new.id_pelapor,
        'laporan_diperbarui',
        'Status laporan diperbarui',
        'Status laporan produk kamu sekarang: ' || new.status || '.',
        jsonb_build_object(
            'id_laporan', new.id_laporan,
            'id_produk', new.id_produk,
            'status', new.status
        )
    );

    return new;
end;
$function$;

revoke all on function public.notify_mavora_report_status() from public, anon, authenticated;
drop trigger if exists trg_notify_mavora_report_status on public.laporan_produk;
create trigger trg_notify_mavora_report_status
after update of status on public.laporan_produk
for each row execute function public.notify_mavora_report_status();

-- Penghitung produk hanya dapat menaikkan jumlah view pada produk milik orang
-- lain yang telah disetujui dan masih tersedia. Client tidak mendapat UPDATE
-- langsung atas kolom jumlah_dilihat.
create or replace function public.increment_mavora_product_view(p_id_produk uuid)
returns bigint
language plpgsql
security definer
set search_path to ''
as $function$
declare
    v_total bigint;
begin
    if auth.uid() is null or not public.akun_aktif() then
        raise exception 'Sesi mahasiswa aktif diperlukan.';
    end if;

    update public.produk
       set jumlah_dilihat = jumlah_dilihat + 1
     where id_produk = p_id_produk
       and id_mahasiswa <> auth.uid()
       and status_moderasi = 'disetujui'
       and status_produk = 'tersedia'
    returning jumlah_dilihat into v_total;

    return coalesce(v_total, 0);
end;
$function$;

revoke all on function public.increment_mavora_product_view(uuid) from public, anon, authenticated;
grant execute on function public.increment_mavora_product_view(uuid) to authenticated;

-- Statistik sosial hanya mengembalikan dua angka milik pengguna yang sedang
-- login; tabel pengikut tidak dibuka untuk pembacaan massal dari client.
create or replace function public.get_mavora_social_counts()
returns table (jumlah_pengikut bigint, jumlah_mengikuti bigint)
language sql
stable
security definer
set search_path to ''
as $function$
    select
        count(*) filter (where id_diikuti = auth.uid()),
        count(*) filter (where id_pengikut = auth.uid())
    from public.pengikut
    where public.akun_aktif()
      and (id_diikuti = auth.uid() or id_pengikut = auth.uid());
$function$;

revoke all on function public.get_mavora_social_counts() from public, anon, authenticated;
grant execute on function public.get_mavora_social_counts() to authenticated;

commit;
