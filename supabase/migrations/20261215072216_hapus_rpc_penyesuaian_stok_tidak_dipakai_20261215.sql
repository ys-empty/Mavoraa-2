-- RPC penyesuaian stok tidak ditemukan sebagai pemanggilan pada service Flutter aktif.
-- Riwayat stok tetap dipertahankan dan dicatat oleh trigger saat produk ditandai terjual.
DROP FUNCTION IF EXISTS public.mavora_adjust_product_stock(uuid, integer, text);
