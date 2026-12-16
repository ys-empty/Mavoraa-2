# Mavora-Dev — Snapshot Database (10 Desember 2026)

Paket ini merupakan snapshot dokumentasi dan SQL struktur database aplikasi Mavora yang diperiksa pada 10 Desember 2026 terhadap project Supabase **Mavora-Dev** (`wyafsalvhoxjaxdrvpbi`).

Folder `2026-12-09` tetap dipertahankan sebagai catatan historis. Folder ini merupakan snapshot yang lebih baru dan menjadi acuan dokumentasi database berikutnya pada branch `docs/mavora-database-audit`.

## Isi paket

### SQL

- `sql/00_schema_tables_constraints.sql` — 13 tabel `public`, 99 kolom, 70 constraint, komentar tabel/kolom, dan indeks.
- `sql/01_functions.sql` — 20 fungsi custom pada schema `public` dan `private`, termasuk definisi fungsi pengelolaan produk, pemeriksaan kata terlarang, dan ACL eksekusi.
- `sql/02_views.sql` — 2 view pada schema `public`.
- `sql/03_rls_policies_grants.sql` — aktivasi RLS, 27 policy `public`, 3 policy `storage.objects`, serta GRANT untuk role aplikasi.
- `sql/04_triggers.sql` — 15 trigger tabel pada `public` dan `auth.users`, serta event trigger `ensure_rls`.
- `sql/05_reference_data.sql` — 13 kategori dan 108 entri kamus kata terlarang.
- `sql/06_storage_realtime_config.sql` — konfigurasi bucket `mavora-public` dan keanggotaan tabel pada publikasi Realtime.

### Metadata

- `metadata/kondisi_project.md` — ringkasan struktur, jumlah data, konfigurasi Storage/Realtime, migrasi, dan batas snapshot.
- `metadata/extensions.md` — inventaris extension PostgreSQL.

## Urutan file untuk rekonstruksi

Jalankan pada project Supabase baru yang sudah memiliki schema dan role bawaan Supabase yang diperlukan. Urutan ini merupakan urutan rekonstruksi objek, bukan instruksi untuk menjalankan ulang di project produksi yang sudah memiliki objek tersebut.

1. `sql/00_schema_tables_constraints.sql`
2. `sql/01_functions.sql`
3. `sql/02_views.sql`
4. `sql/03_rls_policies_grants.sql`
5. `sql/04_triggers.sql`
6. `sql/05_reference_data.sql`
7. `sql/06_storage_realtime_config.sql`

Lakukan uji pemulihan pada project Supabase terpisah sebelum menggunakan paket ini untuk pemulihan yang lebih luas. File snapshot dapat memerlukan penyesuaian terhadap lingkungan Supabase target, extension, role, dan objek bawaan.

## Batas cakupan dan keamanan

Paket ini adalah snapshot definisi objek aplikasi dan data referensi, **bukan physical/full backup PostgreSQL**. Paket ini tidak menyertakan:

- data akun mahasiswa, profil, toko, produk, pesan, percakapan, notifikasi, atau riwayat operasional;
- tabel internal Supabase seperti `auth.users` dan `storage.objects`;
- hash password, token, secret, API key, kredensial, dan konfigurasi Auth provider;
- file biner Storage;
- keseluruhan file historis migration Supabase.

Jumlah baris operasional pada `metadata/kondisi_project.md` hanya berupa hitungan, bukan ekspor isi data. Jangan commit dump yang berisi data pribadi atau secret ke repository.

**Jangan jalankan file snapshot ini langsung pada project produksi Mavora-Dev yang sudah memiliki objek-objek tersebut.** Perintah `CREATE`, `ALTER`, `CREATE POLICY`, atau `CREATE TRIGGER` dapat berbenturan dengan objek yang sudah ada.

Jumlah dan konfigurasi di dalam metadata menggambarkan kondisi yang diperiksa pada 10 Desember 2026. Periksa kembali database sebelum menggunakan snapshot pada tanggal yang lebih baru.
