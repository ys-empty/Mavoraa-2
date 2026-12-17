# Arsip Pemulihan Migration MAVORA

Tanggal pemulihan: 16 Desember 2026

## Isi arsip

Folder ini berisi 37 file SQL yang dipulihkan dari migration ledger
Supabase proyek Mavora-Dev.

## Sumber pemulihan

File diperoleh menggunakan Supabase CLI:

supabase migration fetch --remote=wyafsalvhoxjaxdrvpbi

Sumber isi SQL berasal dari statement yang tersimpan pada tabel
supabase_migrations.schema_migrations.

## Status dan batasan

1. Arsip ini merupakan referensi historis migration yang tercatat pada ledger.
2. File hasil pemulihan tidak dijamin identik byte-per-byte dengan file asli
   yang dahulu dibuat oleh pengembang.
3. Arsip ini bukan folder migration aktif.
4. Jangan menjalankan ulang seluruh file arsip ini pada database Mavora-Dev.
5. Jangan memindahkan file arsip ke supabase/migrations tanpa rekonsiliasi.
6. Ledger tidak menyimpan rollback untuk 37 migration tersebut.
7. Integritas file diperiksa menggunakan SHA-256. Lihat MANIFEST_SHA256.csv.

## Perbandingan dengan repository

Delapan migration tanggal 15 Desember 2026 dibandingkan dengan versi
yang sebelumnya ada di repository.

Hasil perbandingan:
- Seluruh delapan file memiliki hash byte yang berbeda.
- Dua file memiliki perbedaan SQL substantif:
  - 20261215072040_mavora_sync_catalog_product_rules_20261215.sql
  - 20261215081324_hapus_status_nonaktif_dan_simpan_snapshot_percakapan_produk_20261215.sql
- Dua file memiliki perbedaan komentar saja.
- Empat file memiliki urutan token SQL yang sama setelah normalisasi.

Jangan mengganti versi pada supabase/migrations secara otomatis.
Kedua versi perlu dipertahankan untuk dokumentasi dan rekonsiliasi.

Lihat audit tambahan:
supabase/audit/ADDENDUM_PEMULIHAN_LEDGER_2026-12-16.md
