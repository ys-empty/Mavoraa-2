# Audit Riwayat Migration MAVORA — 16 Desember 2026

## Ringkasan

Project Supabase `Mavora-Dev` (`wyafsalvhoxjaxdrvpbi`) mencatat **37 migration** pada `supabase_migrations.schema_migrations`.

Branch GitHub `ys-empty/Mavora` / `docs/mavora-database-audit` hanya memiliki **8 file** pada `supabase/migrations/`. Kedelapan file tersebut cocok dengan delapan migration terbaru yang tercatat di Supabase (15 Desember 2026).

Dengan demikian, **29 migration lebih lama belum tersedia sebagai file individual di `supabase/migrations/`** pada branch yang diperiksa. Snapshot database 9 dan 10 Desember membantu rekonstruksi struktur pada tanggal tersebut, tetapi README snapshot secara eksplisit menyatakan bahwa snapshot bukan kumpulan seluruh file migration historis.

Tidak ada perubahan database atau repository yang dilakukan selama audit.

## 1. Pemeriksaan Supabase

Daftar migration live diperoleh dari migration ledger project pada 16 Desember 2026. Total: 37 versi.

| Rentang waktu | Jumlah migration | File individual di `supabase/migrations/` |
|---|---:|---:|
| 19 November 2026 | 4 | 0 |
| 28 November 2026 | 13 | 0 |
| 29 November 2026 | 6 | 0 |
| 9 Desember 2026 | 4 | 0 |
| 10 Desember 2026 | 2 | 0 |
| 15 Desember 2026 | 8 | 8 |
| **Total** | **37** | **8** |

### Seluruh versi yang tercatat

| Versi | Nama migration | Status di repo |
|---|---|---|
| 20261119085229 | auto_publish_products_without_moderation | Tidak ada file individual |
| 20261119090000 | secure_auto_publish_catalog_and_disable_product_moderation | Tidak ada file individual |
| 20261119094901 | auto_strip_forbidden_words_remove_following | Tidak ada file individual |
| 20261119103747 | remove_follow_fix_session_order_notifications_and_product_relisting | Tidak ada file individual |
| 20261128113850 | dokumentasi_tabel_dan_kolom_bahasa_indonesia | Tidak ada file individual |
| 20261128113932 | dokumentasi_fungsi_dan_view_bahasa_indonesia | Tidak ada file individual |
| 20261128115241 | optimalisasi_evaluasi_fungsi_pada_policy_rls | Tidak ada file individual |
| 20261128115334 | tambahkan_indeks_pendukung_relasi_foreign_key | Tidak ada file individual |
| 20261128115354 | satukan_policy_rls_permisif_tumpang_tindih | Tidak ada file individual |
| 20261128115543 | fitur_panduan_validasi_produk_dan_pengelolaan_chat | Tidak ada file individual |
| 20261128115600 | perbaiki_fungsi_penyaring_kata_terlarang_pesan | Tidak ada file individual |
| 20261128115752 | koreksi_kebijakan_baca_kategori | Tidak ada file individual |
| 20261128115930 | dokumentasi_trigger_dan_policy_rls_bahasa_indonesia | Tidak ada file individual |
| 20261128120021 | dokumentasi_constraint_relasi_dan_policy_storage | Tidak ada file individual |
| 20261128120110 | dokumentasi_seluruh_indeks_bahasa_indonesia | Tidak ada file individual |
| 20261128120228 | perketat_izin_penghapusan_pesan | Tidak ada file individual |
| 20261128120307 | hapus_fungsi_pemicu_lama_tidak_terpakai | Tidak ada file individual |
| 20261129093239 | hapus_fungsi_rpc_duplikat_tidak_terpakai | Tidak ada file individual |
| 20261129093322 | hapus_rpc_follow_dan_moderasi_manual_tidak_terpakai | Tidak ada file individual |
| 20261129094001 | hapus_modul_keranjang_pesanan_riwayat_dan_ulasan_penjual | Tidak ada file individual |
| 20261129094112 | rapikan_riwayat_stok_tanpa_transaksi | Tidak ada file individual |
| 20261129095525 | pindahkan_helper_keamanan_ke_schema_internal | Tidak ada file individual |
| 20261129095626 | batasi_hak_akses_view_katalog_dan_profil | Tidak ada file individual |
| 20261209075219 | hapus_moderasi_laporan_peran_dan_prodi | Tidak ada file individual |
| 20261209142222 | hapus_tabel_ulasan_aplikasi | Tidak ada file individual |
| 20261209150151 | tolak_semua_kata_terlarang_dan_ikuti_toko | Tidak ada file individual |
| 20261209150301 | hapus_constraint_pengikut_toko_yang_keliru | Tidak ada file individual |
| 20261210141618 | amankan_default_privileges_objek_baru_public | Tidak ada file migration individual; snapshot akhir privilege ada |
| 20261210145225 | cabut_seluruh_default_privileges_objek_baru_public | Tidak ada file migration individual; snapshot akhir privilege ada |
| 20261215072040 | mavora_sync_catalog_product_rules_20261215 | Ada di `supabase/migrations/` |
| 20261215072216 | hapus_rpc_penyesuaian_stok_tidak_dipakai_20261215 | Ada di `supabase/migrations/` |
| 20261215073015 | mavora_remove_stock_behavior_from_product_trigger_20261215 | Ada di `supabase/migrations/` |
| 20261215080401 | hapus_riwayat_stok_aktifkan_hapus_produk_20261215 | Ada di `supabase/migrations/` |
| 20261215080931 | hapus_kolom_stok_dari_produk_dan_katalog_20261215 | Ada di `supabase/migrations/` |
| 20261215081324 | hapus_status_nonaktif_dan_simpan_snapshot_percakapan_produk_20261215 | Ada di `supabase/migrations/` |
| 20261215081532 | hapus_fitur_pengikut_toko_dan_rpc_social_counts_20261215 | Ada di `supabase/migrations/` |
| 20261215081832 | tambahkan_id_toko_ke_view_profil_penjual_20261215 | Ada di `supabase/migrations/` |

## 2. Isi repository yang terkait

### `supabase/migrations/`

Berisi tepat delapan migration tanggal 15 Desember. Semua delapan versi tersebut cocok dengan delapan versi terakhir pada ledger Supabase.

### `supabase/archive/legacy_migrations/`

Berisi `20261119000100_mavora_client_permissions_and_student_email.sql`. Versi `20261119000100` **tidak tercatat** dalam migration ledger saat ini. File ini mengacu pada rancangan lama, antara lain `mahasiswa.prodi`, `produk.stok`, `ulasan_aplikasi`, `pengikut`, kolom moderasi produk, dan tabel laporan. Jangan pindahkan file ini ke folder migration aktif atau menjalankannya pada database saat ini.

### `supabase/audit/arsip_migration_terapkan/`

Berisi versi awal SQL untuk migration `20261215081324`. Versi arsip ini memiliki verifikasi jumlah baris yang dikunci pada nilai tertentu (5 percakapan, 5 snapshot, 5 pesan, 1 produk). Versi aktif di `supabase/migrations/` sudah menggantinya dengan pemeriksaan invariant yang tidak bergantung pada jumlah data tetap. Pertahankan file awal sebagai arsip audit; jangan menjalankannya ulang.

### `supabase/snapshots/2026-12-09` dan `2026-12-10`

Masing-masing berisi tujuh file SQL snapshot (schema/constraint, functions, views, RLS/grants, triggers, reference data, Storage/Realtime) beserta metadata. README menyatakan snapshot **bukan** kumpulan 27 migration historis dan bukan full backup PostgreSQL.

Metadata snapshot 9 dan 10 Desember menyebut migration ledger berisi 27 versi dengan versi terbaru `20261209150301`. Ledger live sekarang menunjukkan dua migration 10 Desember dan delapan migration 15 Desember setelah titik snapshot tersebut.

### `supabase/snapshots/2026-12-15`

Berisi `07_default_privileges.sql` dan README. File tersebut merekam konfigurasi akhir default privileges, bukan salinan dua migration 10 Desember yang tercatat pada ledger.

## 3. Kesimpulan

1. Riwayat live Supabase berisi 37 migration.
2. Repository memiliki delapan file migration individual yang cocok dengan delapan migration 15 Desember.
3. Dua puluh sembilan migration sebelumnya tidak tersedia sebagai file migration individual pada branch ini.
4. Snapshot 9/10 Desember dapat menjadi dasar rekonstruksi objek database pada tanggal snapshot, tetapi tidak menggantikan source migration historis dan tidak mencakup semua data operasional atau objek internal Supabase.
5. File legacy `20261119000100` dan versi awal `20261215081324` harus tetap diperlakukan sebagai arsip, bukan migration aktif.

**Status bukti kepada dosen:** repository sudah menunjukkan delapan migration terakhir dan snapshot struktur database, tetapi belum dapat diklaim memiliki seluruh 37 file migration asli atau riwayat replay yang sepenuhnya reproduktif dari nol.

## 4. Rekomendasi tindak lanjut

- Pertahankan delapan migration 15 Desember di `supabase/migrations/` tanpa menjalankannya kembali pada project live karena semuanya sudah tercatat di ledger.
- Pertahankan snapshot 9/10/15 Desember dan kedua arsip legacy sebagai dokumentasi historis.
- Jangan membuat ulang 29 migration yang hilang dengan menebak isi SQL berdasarkan nama atau snapshot.
- Untuk bukti akademik, tampilkan migration ledger Supabase, folder `supabase/migrations/`, snapshot SQL beserta README batasannya, dan laporan audit ini secara berdampingan.
- Bila diperlukan rekonstruksi dari nol, lakukan uji restore snapshot pada project Supabase terpisah terlebih dahulu, lalu susun proses penerapan perubahan setelah titik snapshot berdasarkan SQL yang benar-benar tersedia dan diverifikasi.

## 5. Pemeriksaan seluruh branch GitHub

Selain branch audit, diperiksa juga branch `main` dan `feature/mavora-supabase`.

| Branch | File pada `supabase/migrations/` | Temuan |
|---|---:|---|
| `docs/mavora-database-audit` | 8 | Delapan migration 15 Desember; semuanya cocok dengan ledger live. |
| `main` | 9 | Delapan file yang sama ditambah `20261211_product_listing_guard.sql`. File tambahan tidak cocok dengan versi mana pun di ledger live. |
| `feature/mavora-supabase` | 1 | Hanya `20261119000100_mavora_client_permissions_and_student_email.sql`, file lama yang tidak tercatat pada ledger live. |

### File tambahan di `main`: `20261211_product_listing_guard.sql`

File ini **jangan dipindahkan ke branch audit atau dijalankan**. Pemeriksaan statis menunjukkan file merujuk kolom `produk.stok` dan `v.stok`, sedangkan schema live saat ini sudah tidak memiliki kolom stok. File juga berisi daftar kata terlarang hard-coded dan definisi view katalog versi lama. Versi ini tidak tercatat sebagai migration yang diterapkan pada ledger live.

### Riwayat commit folder migration

Riwayat GitHub untuk path `supabase/migrations` memperlihatkan satu file legacy yang pernah ditambahkan pada 19 November, kemudian direktori Supabase lama dihapus pada 9 Desember. Delapan file migration baru masuk melalui konsolidasi 15 Desember. Tidak ditemukan 29 file migration historis lainnya pada branch yang diperiksa maupun riwayat path tersebut.

## 6. Kesimpulan tambahan dari pemeriksaan branch

- File migration yang cocok dengan migration ledger live tetap hanya delapan migration tanggal 15 Desember.
- `main` memiliki satu file ekstra yang tidak tercatat di ledger dan tidak kompatibel dengan schema live saat ini karena masih mengacu pada `stok`.
- `feature/mavora-supabase` hanya menyimpan satu migration legacy yang juga tidak tercatat di ledger live.
- Jangan menggabungkan seluruh isi folder migration dari semua branch secara otomatis. Pilih hanya file yang sudah diverifikasi terhadap ledger dan schema live.
