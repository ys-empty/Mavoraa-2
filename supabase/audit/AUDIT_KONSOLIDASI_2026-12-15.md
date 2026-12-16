# Audit Konsolidasi File Perubahan Mavora — 15 Desember 2026

## 1. Ruang lingkup

Audit membandingkan lima arsip: `Mavora-Supabase-Sync-2026-12-15-v2.zip` dan paket Database Stage 1–4. Hasilnya dicocokkan dengan migration ledger dan keadaan database Mavora-Dev. Tidak ada file Flutter yang diperiksa atau diubah pada tahap audit ini.

## 2. Temuan file

| Arsip sumber | Temuan | Keputusan konsolidasi |
|---|---|---|
| Sync v2 | Memuat migration awal 07:20–08:04, tetapi README dan laporan auditnya menjelaskan keadaan sebelum kolom stok, status nonaktif, dan Ikuti Toko dihapus. | Ambil tiga migration unik 07:20, 07:22, 07:30; migration 08:04 dipilih dari Stage 1 sebagai salinan kanonis. README/audit lama tidak dipakai sebagai dokumentasi kondisi akhir. |
| Stage 1 | Memuat migration 08:04 dan 08:09. Versi 08:04 juga ada di Sync v2 dengan perbedaan komentar. | Simpan satu file 08:04 dan satu file unik 08:09. |
| Stage 2 | Memuat migration 08:13 dan laporan audit. Blok verifikasi awal mengharuskan jumlah data tepat 5 percakapan, 5 snapshot, 5 pesan, dan 1 produk. | Pertahankan struktur dan operasi data, ganti validasi hitungan tetap dengan pemeriksaan invariant yang portable. SQL awal tetap disimpan di folder arsip audit. |
| Stage 3 | Menghapus tabel pengikut toko dan RPC penghitung sosial. | Pertahankan migration 08:15. Jangan hapus tabel `favorit` produk. |
| Stage 4 | Menambahkan `id_toko` dan `status_toko` ke `view_profil_penjual`. | Pertahankan migration 08:18. |

## 3. Daftar migration final

Delapan versi berikut ditemukan di `supabase_migrations.schema_migrations` Mavora-Dev dan disediakan dalam urutan yang sama:

1. `20261215072040_mavora_sync_catalog_product_rules_20261215.sql`
2. `20261215072216_hapus_rpc_penyesuaian_stok_tidak_dipakai_20261215.sql`
3. `20261215073015_mavora_remove_stock_behavior_from_product_trigger_20261215.sql`
4. `20261215080401_hapus_riwayat_stok_aktifkan_hapus_produk_20261215.sql`
5. `20261215080931_hapus_kolom_stok_dari_produk_dan_katalog_20261215.sql`
6. `20261215081324_hapus_status_nonaktif_dan_simpan_snapshot_percakapan_produk_20261215.sql`
7. `20261215081532_hapus_fitur_pengikut_toko_dan_rpc_social_counts_20261215.sql`
8. `20261215081832_tambahkan_id_toko_ke_view_profil_penjual_20261215.sql`

**Catatan Stage 2:** versi yang ada di ledger sudah diterapkan pada database live. Versi dalam folder migration release mengganti blok `DO $verify$` yang menghitung baris secara tetap dengan pemeriksaan: tidak boleh ada status produk invalid, dan percakapan tanpa `id_produk` harus memiliki snapshot nama, harga, dan waktu penghapusan. Foto boleh NULL bila produk tidak memiliki gambar. Operasi DDL dan penghapusan datanya tidak diubah. Salinan SQL awal disimpan di `supabase/audit/arsip_migration_terapkan/20261215081324_versi_awal_terapkan.sql`.

## 4. Kondisi Mavora-Dev setelah Stage 4

| Pemeriksaan | Hasil |
|---|---:|
| Tabel public | 11 |
| Tabel public dengan RLS aktif | 11/11 |
| View public | 2 |
| Policy RLS public | 23 |
| `mahasiswa` | 7 baris |
| `toko` | 2 baris |
| `produk` | 1 baris |
| `favorit` | 2 baris |
| `percakapan` | 5 baris |
| `pesan` | 5 baris |
| `gambar_produk` | 1 baris |
| `kata_terlarang` | 108 baris |

Verifikasi khusus:
- `riwayat_stok` sudah tidak ada.
- `produk.stok` sudah tidak ada.
- `pengikut_toko` dan `get_mavora_social_counts()` sudah tidak ada.
- Tidak ada produk dengan status di luar `tersedia` dan `terjual`.
- Lima percakapan tetap ada dan lima pesan tetap ada; semua percakapan tanpa ID produk memiliki snapshot nama, harga, dan waktu penghapusan.
- Kedua toko memiliki profil pemilik dan keduanya aktif.
- `view_profil_penjual` dan `view_katalog_produk` memakai `security_invoker=true`; akses SELECT tersedia untuk `authenticated` dan tidak tersedia untuk `anon`.
- Uji role `authenticated` untuk pencarian toko, pembacaan profil dengan `id_toko`, dan filter produk toko berhasil.

## 5. Hal yang perlu dilakukan berikutnya

1. Sinkronkan delapan migration ke `ys-empty/Mavora` branch `docs/mavora-database-audit`. Pertahankan snapshot historis 9 dan 10 Desember.
2. Review diff sebelum commit. Jangan mengimpor kelima ZIP secara berurutan dan jangan membuat duplikasi versi `20261215080401`.
3. Jangan menjalankan migration ini lagi pada Mavora-Dev; semua delapan versi sudah tercatat.
4. Setelah repository rapi, tim Flutter dapat menyesuaikan empat area: menghilangkan field stok, mengganti status nonaktif menjadi hapus, menghapus pemanggilan fitur Ikuti Toko (tetapi tetap mempertahankan favorit produk), dan menghubungkan kartu hasil pencarian toko ke profil berdasarkan `id_toko`.
5. Setelah perubahan Flutter selesai, lakukan integration test terhadap insert/update/delete produk, percakapan produk yang dihapus, favorit produk, pencarian toko, profil toko, dan daftar produk per toko.

## 6. Batas audit

Audit ini memeriksa paket migration, file dokumentasi di dalam ZIP, migration ledger, struktur tabel/view/RLS, dan beberapa query uji akses pada database live. Audit ini bukan pengujian penuh seluruh aplikasi atau audit menyeluruh konfigurasi Storage/Auth.
