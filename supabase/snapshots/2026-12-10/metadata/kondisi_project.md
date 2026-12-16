# Metadata Project Supabase Mavora-Dev

**Tanggal pemeriksaan:** 10 Desember 2026 (Asia/Jakarta)  
**Project ref:** `wyafsalvhoxjaxdrvpbi`  
**Versi PostgreSQL:** `17.12`  
**Branch dokumentasi:** `docs/mavora-database-audit`

## Ringkasan struktur aplikasi

| Komponen | Jumlah |
|---|---:|
| Tabel fisik pada schema `public` | 13 |
| Kolom pada tabel fisik `public` | 99 |
| View pada schema `public` | 2 |
| Constraint pada tabel `public` | 70 |
| Policy RLS pada `public` | 27 |
| Policy pada `storage.objects` | 3 |
| Tabel `public` dengan RLS aktif | 13 dari 13 |
| Fungsi custom pada `public` dan `private` | 20 |
| Trigger tabel pada `public` dan `auth.users` | 15 |
| Event trigger custom | 1 (`ensure_rls`) |

## Tabel public

| No. | Tabel | Jumlah baris saat pemeriksaan |
|---:|---|---:|
| 1 | `mahasiswa` | 4 |
| 2 | `profil_pengguna` | 4 |
| 3 | `toko` | 0 |
| 4 | `kategori` | 13 |
| 5 | `produk` | 2 |
| 6 | `gambar_produk` | 2 |
| 7 | `favorit` | 2 |
| 8 | `percakapan` | 1 |
| 9 | `pesan` | 1 |
| 10 | `notifikasi` | 1 |
| 11 | `riwayat_stok` | 0 |
| 12 | `pengikut_toko` | 0 |
| 13 | `kata_terlarang` | 108 |

Jumlah baris merupakan hitungan pada waktu pemeriksaan dan dapat berubah. Isi data personal maupun operasional tidak disertakan dalam snapshot SQL.

## View

Dua view pada schema `public`:

- `view_katalog_produk`
- `view_profil_penjual`

## Fungsi

Terdapat 20 fungsi custom pada schema `public` dan `private`. Tiga helper berada pada schema `private`; fungsi lainnya berada pada schema `public`. Definisi dan ACL fungsi terdapat pada `sql/01_functions.sql`.

Fungsi penting mencakup pemeriksaan akun aktif, validasi kata terlarang, pengelolaan stok, pembuatan dan pembaruan produk, perubahan status produk, pengelolaan pesan, serta pemicu otomatis database.

## RLS dan hak akses

- Semua 13 tabel fisik `public` mengaktifkan RLS.
- Terdapat 27 policy pada schema `public` dan 3 policy pada `storage.objects`.
- Role `anon` tidak diberi akses langsung ke tabel aplikasi.
- Role `authenticated` menggunakan kombinasi GRANT tingkat tabel/kolom dan policy RLS.
- Izin `INSERT` pada tabel tertentu dibatasi ke kolom input yang diperlukan. Nilai seperti ID otomatis, timestamp, dan ringkasan percakapan dikelola oleh database atau trigger sesuai definisi objek.

RLS menentukan baris yang boleh diakses; GRANT menentukan operasi/kolom yang boleh dipanggil role. Keduanya harus diperiksa bersama.

## Trigger

Terdapat 15 trigger tabel:

- 2 trigger pada `auth.users`;
- 13 trigger pada tabel schema `public`.

Terdapat 1 event trigger aktif bernama `ensure_rls`, yang menjalankan `public.rls_auto_enable()` pada akhir perintah DDL yang sesuai.

Definisi trigger tersedia di `sql/04_triggers.sql`.

## Data referensi

- Kategori: 13 baris.
- Kamus kata terlarang: 108 baris.
- Kata aktif: 108.
- Kata aktif dengan tindakan `tolak`: 108.

Data referensi tersebut disimpan pada `sql/05_reference_data.sql`. Data akun, produk, percakapan, dan data operasional lainnya tidak diekspor.

## Storage

| Properti | Nilai |
|---|---|
| Bucket | `mavora-public` |
| Public | `true` |
| Batas ukuran file | 5.242.880 byte (5 MiB) |
| MIME type yang diizinkan | `image/jpeg`, `image/png`, `image/webp` |
| Jumlah objek saat pemeriksaan | 15 |
| Objek tanpa `owner_id` | 13 |

Metadata Storage dan konfigurasi bucket dicatat pada SQL snapshot. File biner dan isi tabel `storage.objects` tidak disertakan.

## Realtime

Tabel yang terdaftar pada publikasi `supabase_realtime` saat pemeriksaan:

- `public.notifikasi`
- `public.percakapan`
- `public.pesan`

## Extension PostgreSQL

Inventaris extension beserta versi dan schema tersedia di `metadata/extensions.md`.

## Migrasi Supabase

Pada saat pemeriksaan, Supabase mencatat 27 migrasi. Versi terawal yang tercatat adalah `20261119085229`; versi terbaru adalah `20261209150301`.

Empat migrasi paling akhir yang relevan:

- `20261209075219_hapus_moderasi_laporan_peran_dan_prodi`
- `20261209142222_hapus_tabel_ulasan_aplikasi`
- `20261209150151_tolak_semua_kata_terlarang_dan_ikuti_toko`
- `20261209150301_hapus_constraint_pengikut_toko_yang_keliru`

Folder snapshot ini tidak berisi seluruh 27 file migration historis. Snapshot dibuat dari pemeriksaan objek live, bukan hasil penggabungan atau rekonstruksi semua migration.

## Batas snapshot

Paket snapshot ini tidak mencakup `auth.users`, tabel internal Supabase, data personal/operasional, file Storage, secret, atau keseluruhan migration historis. Gunakan backup resmi terpisah untuk kebutuhan backup data lengkap dan simpan secara aman.
