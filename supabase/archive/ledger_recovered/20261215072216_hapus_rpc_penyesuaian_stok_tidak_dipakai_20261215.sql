-- RPC penyesuaian stok tidak memiliki pemanggil pada service Flutter aktif.
-- Riwayat stok tetap dipertahankan dan diisi oleh trigger saat produk ditandai terjual.
DROP FUNCTION IF EXISTS public.mavora_adjust_product_stock(uuid, integer, text);;
