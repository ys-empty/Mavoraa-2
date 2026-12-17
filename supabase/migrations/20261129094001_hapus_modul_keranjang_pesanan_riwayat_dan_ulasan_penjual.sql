
-- 1. Hapus view yang khusus mendukung transaksi dan ulasan penjual.
DROP VIEW IF EXISTS public.view_riwayat_pembelian;
DROP VIEW IF EXISTS public.view_riwayat_penjualan;
DROP VIEW IF EXISTS public.view_ulasan_penjual;
DROP VIEW IF EXISTS public.view_rating_penjual;

-- 2. Hapus trigger dan fungsi deduplikasi notifikasi pesanan.
DROP TRIGGER IF EXISTS trg_dedupe_mavora_order_notification ON public.notifikasi;
DROP FUNCTION IF EXISTS public.dedupe_mavora_order_notification();

-- 3. Hapus RPC keranjang, checkout, perubahan status pesanan,
--    serta RPC edit produk lama yang bergantung pada tabel transaksi.
DROP FUNCTION IF EXISTS public.mavora_cart_add(uuid, integer);
DROP FUNCTION IF EXISTS public.mavora_cart_remove(uuid);
DROP FUNCTION IF EXISTS public.mavora_cart_set_quantity(uuid, integer);
DROP FUNCTION IF EXISTS public.mavora_checkout_cart(text, text);
DROP FUNCTION IF EXISTS public.mavora_update_order_status(uuid, text);
DROP FUNCTION IF EXISTS public.mavora_update_product(
  uuid, uuid, text, text, numeric, integer, text, text, text
);

-- 4. Riwayat stok tetap dipakai untuk pencatatan perubahan inventaris.
--    Hapus hanya tautan opsional ke pesanan karena modul pesanan dihentikan.
ALTER TABLE public.riwayat_stok
  DROP CONSTRAINT IF EXISTS riwayat_stok_id_pesanan_fkey;
DROP INDEX IF EXISTS public.indeks_riwayat_stok_id_pesanan;
ALTER TABLE public.riwayat_stok
  DROP COLUMN IF EXISTS id_pesanan;

-- 5. Hapus tabel modul yang dipastikan kosong dan tidak lagi digunakan.
DROP TABLE IF EXISTS public.detail_pesanan;
DROP TABLE IF EXISTS public.keranjang;
DROP TABLE IF EXISTS public.ulasan;
DROP TABLE IF EXISTS public.pesanan;
;
