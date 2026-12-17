
-- Indeks pendukung untuk kolom foreign key yang belum memiliki indeks.
-- Indeks ini membantu pencarian relasi dan pemeriksaan saat baris induk diubah
-- atau dihapus. Nama indeks menggunakan pola Bahasa Indonesia.

CREATE INDEX IF NOT EXISTS indeks_detail_pesanan_id_produk
  ON public.detail_pesanan (id_produk);

CREATE INDEX IF NOT EXISTS indeks_favorit_id_produk
  ON public.favorit (id_produk);

CREATE INDEX IF NOT EXISTS indeks_keranjang_id_produk
  ON public.keranjang (id_produk);

CREATE INDEX IF NOT EXISTS indeks_laporan_produk_id_moderator
  ON public.laporan_produk (id_moderator);

CREATE INDEX IF NOT EXISTS indeks_laporan_produk_id_produk
  ON public.laporan_produk (id_produk);

CREATE INDEX IF NOT EXISTS indeks_percakapan_id_produk
  ON public.percakapan (id_produk);

CREATE INDEX IF NOT EXISTS indeks_pesan_id_pengirim
  ON public.pesan (id_pengirim);

CREATE INDEX IF NOT EXISTS indeks_produk_id_moderator
  ON public.produk (id_moderator);

CREATE INDEX IF NOT EXISTS indeks_riwayat_stok_id_mahasiswa
  ON public.riwayat_stok (id_mahasiswa);

CREATE INDEX IF NOT EXISTS indeks_riwayat_stok_id_pesanan
  ON public.riwayat_stok (id_pesanan);

CREATE INDEX IF NOT EXISTS indeks_ulasan_id_pembeli
  ON public.ulasan (id_pembeli);

COMMENT ON INDEX public.indeks_detail_pesanan_id_produk IS
  'Indeks untuk mempercepat pencarian rincian pesanan berdasarkan produk.';
COMMENT ON INDEX public.indeks_favorit_id_produk IS
  'Indeks untuk mempercepat pencarian pengguna yang menyimpan suatu produk sebagai favorit.';
COMMENT ON INDEX public.indeks_keranjang_id_produk IS
  'Indeks untuk mempercepat pencarian item keranjang yang merujuk pada suatu produk.';
COMMENT ON INDEX public.indeks_laporan_produk_id_moderator IS
  'Indeks pendukung relasi moderator yang menangani laporan produk.';
COMMENT ON INDEX public.indeks_laporan_produk_id_produk IS
  'Indeks pendukung relasi laporan yang merujuk pada produk.';
COMMENT ON INDEX public.indeks_percakapan_id_produk IS
  'Indeks untuk mempercepat pencarian percakapan berdasarkan produk.';
COMMENT ON INDEX public.indeks_pesan_id_pengirim IS
  'Indeks untuk mempercepat pencarian pesan berdasarkan mahasiswa pengirim.';
COMMENT ON INDEX public.indeks_produk_id_moderator IS
  'Indeks pendukung pencarian produk berdasarkan moderator yang meninjau.';
COMMENT ON INDEX public.indeks_riwayat_stok_id_mahasiswa IS
  'Indeks untuk mempercepat pencarian riwayat stok berdasarkan mahasiswa.';
COMMENT ON INDEX public.indeks_riwayat_stok_id_pesanan IS
  'Indeks untuk mempercepat pencarian riwayat stok berdasarkan pesanan.';
COMMENT ON INDEX public.indeks_ulasan_id_pembeli IS
  'Indeks pendukung pencarian ulasan berdasarkan mahasiswa pembeli.';
;
