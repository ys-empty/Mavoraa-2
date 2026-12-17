
ALTER TABLE public.riwayat_stok
  DROP CONSTRAINT IF EXISTS riwayat_stok_jenis_perubahan_check;

ALTER TABLE public.riwayat_stok
  ADD CONSTRAINT riwayat_stok_jenis_perubahan_check
  CHECK (jenis_perubahan IN ('penambahan','penyesuaian'));

COMMENT ON TABLE public.riwayat_stok IS
  'Mencatat perubahan stok produk oleh pemiliknya, termasuk jumlah sebelum dan sesudah perubahan. Tabel ini khusus untuk riwayat inventaris, bukan riwayat transaksi pembelian.';

COMMENT ON COLUMN public.riwayat_stok.jenis_perubahan IS
  'Jenis penyesuaian inventaris, yaitu penambahan stok atau penyesuaian stok.';

COMMENT ON COLUMN public.riwayat_stok.id_produk IS
  'Produk yang stoknya mengalami perubahan; dapat NULL jika produk terkait sudah dihapus.';
;
