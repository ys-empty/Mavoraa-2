
-- Mavora: publish products immediately without admin moderation.
begin;

-- New rows default to published.
alter table public.produk
  alter column status_moderasi set default 'disetujui';

-- Any client/admin write keeps the product in the published state.
create or replace function public.force_product_auto_publish()
returns trigger
language plpgsql
set search_path to ''
as $function$
begin
    new.status_moderasi := 'disetujui';
    new.catatan_moderasi := null;
    new.id_moderator := null;
    new.ditinjau_pada := null;
    return new;
end;
$function$;

revoke all on function public.force_product_auto_publish() from public, anon, authenticated;

-- Editing product details must no longer send the product back to review.
drop trigger if exists reset_product_moderation_before_edit on public.produk;

drop trigger if exists trg_produk_auto_publish on public.produk;
create trigger trg_produk_auto_publish
before insert or update on public.produk
for each row
execute function public.force_product_auto_publish();

-- Existing waiting/rejected products are now published as well.
update public.produk
   set status_moderasi = 'disetujui',
       catatan_moderasi = null,
       id_moderator = null,
       ditinjau_pada = null
 where status_moderasi <> 'disetujui';

-- Catalog visibility no longer depends on moderation status.
create or replace view public.view_katalog_produk as
select
    p.id_produk,
    p.id_mahasiswa,
    p.id_kategori,
    k.nama_kategori,
    p.nama_produk,
    p.deskripsi,
    p.harga,
    p.stok,
    p.kondisi,
    p.lokasi_cod,
    p.status_produk,
    p.jumlah_dilihat,
    p.dibuat_pada,
    p.diperbarui_pada,
    pg.nama_tampilan as nama_penjual,
    pg.username as username_penjual,
    pg.bio as bio_penjual,
    pg.foto_profil_path,
    t.nama_toko,
    t.nomor_whatsapp as whatsapp_penjual,
    t.alamat as alamat_toko,
    t.latitude as latitude_toko,
    t.longitude as longitude_toko,
    t.foto_toko_path,
    (
        select gp.storage_path
          from public.gambar_produk gp
         where gp.id_produk = p.id_produk
         order by gp.urutan
         limit 1
    ) as foto_utama
from public.produk p
join public.kategori k on k.id_kategori = p.id_kategori
join public.profil_pengguna pg on pg.id_mahasiswa = p.id_mahasiswa
left join public.toko t on t.id_mahasiswa = p.id_mahasiswa
where p.status_produk in ('tersedia', 'terjual');

-- Product rows are visible according to account/seller/product availability,
-- not whether an admin has approved them.
drop policy if exists produk_read_catalog_or_own on public.produk;
create policy produk_read_catalog_or_own
on public.produk
for select
to authenticated
using (
    is_staff()
    or (
        akun_aktif()
        and (
            (
                status_produk in ('tersedia', 'terjual')
                and mahasiswa_aktif(id_mahasiswa)
            )
            or id_mahasiswa = auth.uid()
        )
    )
);

-- Product images follow the same visibility rule and no longer wait for review.
drop policy if exists gambar_produk_read_visible on public.gambar_produk;
create policy gambar_produk_read_visible
on public.gambar_produk
for select
to authenticated
using (
    exists (
        select 1
          from public.produk p
         where p.id_produk = gambar_produk.id_produk
           and (
               p.status_produk in ('tersedia', 'terjual')
               or p.id_mahasiswa = auth.uid()
               or is_staff()
           )
    )
);

commit;
;
