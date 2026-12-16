-- MAVORA: enforce minimum product price and prohibited-listing screening
-- on the database as well as the Flutter client.
ALTER TABLE public.produk
  DROP CONSTRAINT IF EXISTS cek_harga_produk_minimum;
ALTER TABLE public.produk
  ADD CONSTRAINT cek_harga_produk_minimum CHECK (harga >= 1000);

CREATE OR REPLACE FUNCTION public.mavora_reject_prohibited_product()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  content text;
  prohibited text[] := ARRAY[
    'narkoba', 'sabu', 'ganja', 'kokain', 'heroin', 'ekstasi',
    'senjata api', 'pistol', 'amunisi', 'bom', 'bahan peledak',
    'obat keras', 'barang curian'
  ];
  term text;
BEGIN
  content := lower(coalesce(NEW.nama_produk, '') || ' ' || coalesce(NEW.deskripsi, ''));
  FOREACH term IN ARRAY prohibited LOOP
    IF position(term IN content) > 0 THEN
      RAISE EXCEPTION 'Produk tidak dapat diposting karena memuat kata atau barang yang dilarang.'
        USING ERRCODE = 'check_violation';
    END IF;
  END LOOP;
  IF NEW.harga < 1000 THEN
    RAISE EXCEPTION 'Harga minimal produk adalah Rp1.000.'
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mavora_reject_prohibited_product ON public.produk;
CREATE TRIGGER trg_mavora_reject_prohibited_product
BEFORE INSERT OR UPDATE OF nama_produk, deskripsi, harga
ON public.produk
FOR EACH ROW EXECUTE FUNCTION public.mavora_reject_prohibited_product();


-- Expose the store identifier to product detail so a buyer can follow the seller's store.
CREATE OR REPLACE VIEW public.view_katalog_produk
WITH (security_invoker=true)
AS
SELECT v.id_produk, v.id_mahasiswa, v.id_kategori, v.nama_kategori,
       v.nama_produk, v.deskripsi, v.harga, v.stok, v.kondisi,
       v.lokasi_cod, v.status_produk, v.jumlah_dilihat, v.dibuat_pada,
       v.diperbarui_pada, v.nama_penjual, v.username_penjual,
       v.bio_penjual, v.foto_profil_path, v.nama_toko, v.whatsapp_penjual,
       v.alamat_toko, v.latitude_toko, v.longitude_toko, v.foto_toko_path,
       v.foto_utama, t.id_toko
FROM (
  SELECT p.id_produk, p.id_mahasiswa, p.id_kategori, k.nama_kategori,
         p.nama_produk, p.deskripsi, p.harga, p.stok, p.kondisi,
         p.lokasi_cod, p.status_produk, p.jumlah_dilihat,
         p.dibuat_pada, p.diperbarui_pada,
         pg.nama_tampilan AS nama_penjual, pg.username AS username_penjual,
         pg.bio AS bio_penjual, pg.foto_profil_path,
         t.nama_toko, t.nomor_whatsapp AS whatsapp_penjual,
         t.alamat AS alamat_toko, t.latitude AS latitude_toko,
         t.longitude AS longitude_toko, t.foto_toko_path,
         (SELECT gp.storage_path FROM public.gambar_produk gp
          WHERE gp.id_produk = p.id_produk ORDER BY gp.urutan LIMIT 1) AS foto_utama,
         p.id_mahasiswa AS owner_id_for_store_join
  FROM public.produk p
  JOIN public.kategori k ON k.id_kategori = p.id_kategori
  JOIN public.profil_pengguna pg ON pg.id_mahasiswa = p.id_mahasiswa
  LEFT JOIN public.toko t ON t.id_mahasiswa = p.id_mahasiswa
  WHERE p.status_produk::text = ANY (ARRAY['tersedia'::character varying, 'terjual'::character varying]::text[])
) v
LEFT JOIN public.toko t ON t.id_mahasiswa = v.owner_id_for_store_join;
