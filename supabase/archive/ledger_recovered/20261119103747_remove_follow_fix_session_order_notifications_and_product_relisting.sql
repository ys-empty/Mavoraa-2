-- MAVORA update 007
begin;

drop function if exists public.mavora_is_following(uuid);
drop function if exists public.mavora_set_follow(uuid, boolean);
drop function if exists public.get_mavora_social_counts();

drop policy if exists pengikut_read_involved_users on public.pengikut;
drop policy if exists pengikut_insert_own_active on public.pengikut;
drop policy if exists pengikut_delete_own on public.pengikut;
alter table public.pengikut enable row level security;
revoke all on table public.pengikut from public, anon, authenticated;

create or replace function public.mavora_create_product(
    p_id_kategori uuid,
    p_nama_produk text,
    p_deskripsi text,
    p_harga numeric,
    p_stok integer,
    p_kondisi text,
    p_lokasi_cod text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
    v_user uuid := auth.uid();
    v_name text;
    v_description text;
    v_id uuid;
begin
    if v_user is null or not public.akun_aktif() then
        raise exception 'Sesi mahasiswa aktif diperlukan.';
    end if;
    if p_harga is null or p_harga <= 0 then
        raise exception 'Harga produk harus lebih dari nol.';
    end if;
    if p_stok is null or p_stok <= 0 then
        raise exception 'Stok awal harus lebih dari nol.';
    end if;
    if p_kondisi not in ('baru','bekas','bekas_seperti_baru','bekas_kondisi_baik','bekas_mulus','tidak_memiliki_kondisi') then
        raise exception 'Kondisi produk tidak valid.';
    end if;
    if p_lokasi_cod not in ('dompak','senggarang','dirumah') then
        raise exception 'Lokasi COD tidak valid.';
    end if;
    if not exists (
        select 1 from public.kategori k
         where k.id_kategori = p_id_kategori and k.status = 'aktif'
    ) then
        raise exception 'Kategori produk tidak tersedia.';
    end if;

    v_name := public.mavora_strip_forbidden_words(p_nama_produk);
    v_description := public.mavora_strip_forbidden_words(p_deskripsi);
    if pg_catalog.btrim(coalesce(v_name, '')) = '' then
        raise exception 'Nama produk kosong setelah kata terlarang dihapus.';
    end if;
    if pg_catalog.btrim(coalesce(v_description, '')) = '' or pg_catalog.char_length(v_description) > 1000 then
        raise exception 'Deskripsi produk tidak valid setelah penyaringan kata terlarang.';
    end if;

    insert into public.produk (
        id_mahasiswa, id_kategori, nama_produk, deskripsi, harga, stok,
        kondisi, lokasi_cod, status_moderasi, status_produk
    ) values (
        v_user, p_id_kategori, v_name, v_description, p_harga, p_stok,
        p_kondisi, p_lokasi_cod, 'disetujui', 'nonaktif'
    ) returning id_produk into v_id;

    return v_id;
end;
$function$;

create or replace function public.mavora_update_product(
    p_id_produk uuid,
    p_id_kategori uuid,
    p_nama_produk text,
    p_deskripsi text,
    p_harga numeric,
    p_stok integer,
    p_kondisi text,
    p_lokasi_cod text,
    p_status_produk text
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
    v_user uuid := auth.uid();
    v_owner uuid;
    v_name text;
    v_description text;
begin
    if v_user is null or not public.akun_aktif() then
        raise exception 'Sesi mahasiswa aktif diperlukan.';
    end if;

    select p.id_mahasiswa into v_owner
      from public.produk p
     where p.id_produk = p_id_produk
     for update;
    if not found or v_owner <> v_user then
        raise exception 'Produk tidak ditemukan atau bukan milikmu.';
    end if;

    if p_harga is null or p_harga <= 0 then
        raise exception 'Harga produk harus lebih dari nol.';
    end if;
    if p_stok is null or p_stok < 0 then
        raise exception 'Stok tidak boleh kurang dari nol.';
    end if;
    if p_status_produk not in ('tersedia','terjual','nonaktif') then
        raise exception 'Status produk tidak valid.';
    end if;
    if p_status_produk = 'tersedia' and p_stok <= 0 then
        raise exception 'Masukkan stok lebih dari nol untuk menjual produk kembali.';
    end if;
    if p_status_produk = 'tersedia' and exists (
        select 1
          from public.detail_pesanan d
          join public.pesanan o on o.id_pesanan = d.id_pesanan
         where d.id_produk = p_id_produk
           and o.status_pesanan in ('menunggu_konfirmasi','dikonfirmasi','siap_diserahkan')
    ) then
        raise exception 'Produk masih memiliki pesanan aktif. Selesaikan atau batalkan pesanan sebelum menjual kembali.';
    end if;
    if not exists (
        select 1 from public.kategori k
         where k.id_kategori = p_id_kategori and k.status = 'aktif'
    ) then
        raise exception 'Kategori produk tidak tersedia.';
    end if;
    if p_kondisi not in ('baru','bekas','bekas_seperti_baru','bekas_kondisi_baik','bekas_mulus','tidak_memiliki_kondisi') then
        raise exception 'Kondisi produk tidak valid.';
    end if;
    if p_lokasi_cod not in ('dompak','senggarang','dirumah') then
        raise exception 'Lokasi COD tidak valid.';
    end if;

    v_name := public.mavora_strip_forbidden_words(p_nama_produk);
    v_description := public.mavora_strip_forbidden_words(p_deskripsi);
    if pg_catalog.btrim(coalesce(v_name, '')) = '' then
        raise exception 'Nama produk kosong setelah kata terlarang dihapus.';
    end if;
    if pg_catalog.btrim(coalesce(v_description, '')) = '' or pg_catalog.char_length(v_description) > 1000 then
        raise exception 'Deskripsi produk tidak valid setelah penyaringan kata terlarang.';
    end if;

    update public.produk
       set id_kategori = p_id_kategori,
           nama_produk = v_name,
           deskripsi = v_description,
           harga = p_harga,
           stok = p_stok,
           kondisi = p_kondisi,
           lokasi_cod = p_lokasi_cod,
           status_produk = p_status_produk,
           status_moderasi = 'disetujui',
           diperbarui_pada = pg_catalog.now()
     where id_produk = p_id_produk;
end;
$function$;

revoke all on function public.mavora_create_product(uuid,text,text,numeric,integer,text,text)
    from public, anon;
revoke all on function public.mavora_update_product(uuid,uuid,text,text,numeric,integer,text,text,text)
    from public, anon;
grant execute on function public.mavora_create_product(uuid,text,text,numeric,integer,text,text)
    to authenticated;
grant execute on function public.mavora_update_product(uuid,uuid,text,text,numeric,integer,text,text,text)
    to authenticated;

drop trigger if exists update_chat_after_new_message on public.pesan;

with ranked as (
    select id_notifikasi,
           row_number() over (
               partition by id_mahasiswa, data->>'id_pesanan'
               order by dibuat_pada, id_notifikasi
           ) as rn
      from public.notifikasi
     where jenis = 'pesanan_baru'
       and data ? 'id_pesanan'
)
delete from public.notifikasi n
 using ranked r
 where n.id_notifikasi = r.id_notifikasi
   and r.rn > 1;

create unique index if not exists uq_notifikasi_pesanan_baru_once
    on public.notifikasi (id_mahasiswa, (data->>'id_pesanan'))
    where jenis = 'pesanan_baru' and data ? 'id_pesanan';

create or replace function public.dedupe_mavora_order_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
    if new.jenis = 'pesanan_baru' and new.data ? 'id_pesanan' then
        perform pg_catalog.pg_advisory_xact_lock(
            pg_catalog.hashtextextended(
                new.id_mahasiswa::text || ':' || (new.data->>'id_pesanan'), 0
            )
        );
        if exists (
            select 1 from public.notifikasi n
             where n.id_mahasiswa = new.id_mahasiswa
               and n.jenis = 'pesanan_baru'
               and n.data->>'id_pesanan' = new.data->>'id_pesanan'
        ) then
            return null;
        end if;
    end if;
    return new;
end;
$function$;

revoke all on function public.dedupe_mavora_order_notification() from public, anon, authenticated;
drop trigger if exists trg_dedupe_mavora_order_notification on public.notifikasi;
create trigger trg_dedupe_mavora_order_notification
before insert on public.notifikasi
for each row execute function public.dedupe_mavora_order_notification();

commit;;
