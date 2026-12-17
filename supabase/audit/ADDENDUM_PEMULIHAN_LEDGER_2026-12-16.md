# Addendum Pemulihan Migration Ledger MAVORA

Tanggal: 16 Desember 2026
Proyek: Mavora-Dev
Supabase Project Ref: wyafsalvhoxjaxdrvpbi

## 1. Hasil pemulihan

Migration ledger Supabase mencatat 37 migration.

Hasil pemeriksaan:
- Total migration di ledger: 37
- Migration dengan statement SQL tersimpan: 37
- Migration tanpa statement SQL: 0
- Migration dengan rollback tersimpan: 0
- File SQL berhasil dipulihkan melalui Supabase CLI: 37

## 2. Distribusi migration

| Periode | Jumlah |
|---|---:|
| 19 November 2026 | 4 |
| 28 November 2026 | 13 |
| 29 November 2026 | 6 |
| 9 Desember 2026 | 4 |
| 10 Desember 2026 | 2 |
| 15 Desember 2026 | 8 |
| Total | 37 |

## 3. Sumber dan metode

File dipulihkan dengan perintah:

supabase migration fetch --remote=wyafsalvhoxjaxdrvpbi

Konten SQL berasal dari statement yang tercatat dalam
supabase_migrations.schema_migrations.

File hasil fetch merupakan representasi statement yang tersimpan pada
ledger, bukan jaminan salinan byte-per-byte dari file asli pengembang.

## 4. Rekonsiliasi delapan migration tanggal 15 Desember

Delapan file hasil pemulihan dibandingkan dengan file yang telah ada
di repository.

Hasil:
- Seluruh delapan file memiliki hash byte berbeda.
- Dua migration memiliki perbedaan SQL substantif:
  1. 20261215072040_mavora_sync_catalog_product_rules_20261215.sql
  2. 20261215081324_hapus_status_nonaktif_dan_simpan_snapshot_percakapan_produk_20261215.sql
- Dua migration berbeda pada komentar saja:
  1. 20261215072216_hapus_rpc_penyesuaian_stok_tidak_dipakai_20261215.sql
  2. 20261215073015_mavora_remove_stock_behavior_from_product_trigger_20261215.sql
- Empat migration memiliki token SQL yang sama setelah normalisasi:
  1. 20261215080401_hapus_riwayat_stok_aktifkan_hapus_produk_20261215.sql
  2. 20261215080931_hapus_kolom_stok_dari_produk_dan_katalog_20261215.sql
  3. 20261215081532_hapus_fitur_pengikut_toko_dan_rpc_social_counts_20261215.sql
  4. 20261215081832_tambahkan_id_toko_ke_view_profil_penjual_20261215.sql

Kedua versi harus dipertahankan. Tidak dilakukan penggantian otomatis
terhadap file migration aktif.

## 5. Keputusan penyimpanan

File hasil pemulihan disimpan di:

supabase/archive/ledger_recovered/

Folder ini merupakan arsip historis dan tidak boleh diperlakukan
sebagai migration aktif.

Folder supabase/migrations tetap dipertahankan sebagai sumber migration
aktif yang ada di repository.

## 6. Keamanan perubahan

Pemulihan dilakukan dengan membaca migration ledger dan menyalin file
ke repository.

Tidak ada SQL hasil pemulihan yang dijalankan ulang ke Supabase.
Tidak ada perubahan kode Flutter.
Tidak ada perubahan data aplikasi.
Tidak ada perubahan skema database dalam proses pemulihan ini.
