# Metadata Project Supabase Mavora-Dev

**Snapshot:** 9 Desember 2026 (Asia/Jakarta)
**Project ref:** `wyafsalvhoxjaxdrvpbi`
**Region:** `ap-southeast-1`
**Status pada saat ekspor:** `ACTIVE_HEALTHY`
**PostgreSQL:** 17.12.0.000

## Ringkasan schema aplikasi

| Komponen | Jumlah |
|---|---:|
| Tabel fisik pada `public` | 13 |
| Kolom pada tabel fisik `public` | 99 |
| View pada `public` | 2 |
| Constraint pada `public` | 70 |
| Policy RLS pada `public` | 27 |
| Policy khusus pada `storage.objects` | 3 |
| Tabel public dengan RLS aktif | 13 dari 13 |
| Fungsi custom `public` + `private` | 18 |
| Trigger tabel `public` + `auth.users` | 15 |
| Event trigger custom | 1 (`ensure_rls`)

## Tabel public yang diekspor

1. `mahasiswa`
2. `profil_pengguna`
3. `toko`
4. `kategori`
5. `produk`
6. `gambar_produk`
7. `favorit`
8. `percakapan`
9. `pesan`
10. `notifikasi`
11. `riwayat_stok`
12. `pengikut_toko`
13. `kata_terlarang`

Dua view: `view_katalog_produk` dan `view_profil_penjual`.

## Data pada saat snapshot

| Tabel | Baris aktual |
|---|---:|
| `mahasiswa` | 1 |
| `profil_pengguna` | 1 |
| `kategori` | 13 |
| `kata_terlarang` | 108 |
| `produk` | 1 |
| `gambar_produk` | 1 |
| `toko` | 0 |
| `favorit` | 0 |
| `pengikut_toko` | 0 |
| `percakapan` | 0 |
| `pesan` | 0 |
| `notifikasi` | 0 |
| `riwayat_stok` | 0 |

File `05_reference_data.sql` mengekspor 13 kategori dan 108 entri kata terlarang. Data mahasiswa, profil, produk uji, gambar, dan data operasional lain sengaja tidak disertakan untuk melindungi data akun/pengguna.

## Aturan kata terlarang

Semua 108 kata aktif menggunakan `tindakan = 'tolak'`. Entri aktif tidak lagi dibedakan antara sensor dan tolak. Fungsi validasi yang digunakan adalah `private.tolak_jika_mengandung_kata_terlarang(text)`.

## Mengikuti toko

Tabel relasi aktif adalah `public.pengikut_toko` dengan kolom:

- `id_mahasiswa` — mahasiswa yang mengikuti.
- `id_toko` — toko yang diikuti.
- `dibuat_pada` — waktu mulai mengikuti.

Policy mencegah mengikuti toko sendiri dan toko nonaktif.

## Storage

| Properti | Nilai |
|---|---|
| Bucket | `mavora-public` |
| Public | `true` |
| Batas file | 5.242.880 byte (5 MiB) |
| MIME type | `image/jpeg`, `image/png`, `image/webp` |
| Objek pada saat snapshot | 14 |
| Objek tanpa owner_id | 13 |

Berkas biner dan baris `storage.objects` tidak disertakan. Policy bucket diekspor ke `sql/03_rls_policies_grants.sql` dan konfigurasi bucket/realtime ada di `sql/06_storage_realtime_config.sql`.

## Realtime

Tabel yang saat snapshot terdaftar pada publikasi `supabase_realtime`:

- `public.notifikasi`
- `public.percakapan`
- `public.pesan`

## Extension yang terpasang

| Extension | Versi |
|---|---|
| `pg_stat_statements` | 1.11 |
| `pgcrypto` | 1.3 |
| `plpgsql` | 1.0 |
| `supabase_vault` | 0.3.2 |
| `uuid-ossp` | 1.1 |

Extension bawaan/terkelola Supabase tidak dibuat ulang oleh paket snapshot ini. Pastikan tersedia pada project target.

## Migrasi Supabase yang tercatat

Jumlah migrasi pada saat snapshot: **27**. Versi terawal yang masih tercatat: `20261119085229`. Versi terbaru: `20261209150301`.

Migrasi terbaru yang relevan:

- `20261209075219_hapus_moderasi_laporan_peran_dan_prodi`
- `20261209142222_hapus_tabel_ulasan_aplikasi`
- `20261209150151_tolak_semua_kata_terlarang_dan_ikuti_toko`
- `20261209150301_hapus_constraint_pengikut_toko_yang_keliru`

Paket snapshot ini tidak berisi keseluruhan 27 file migrasi historis. Snapshot dibuat dari definisi objek live saat pemeriksaan, bukan menyusun ulang file migrasi lama.


## Catatan tentang dump

Snapshot ini dibentuk dari introspeksi katalog PostgreSQL pada project live. Ini merekam seluruh objek aplikasi `public` dan `private` yang diperiksa beserta policy Storage yang dibuat Mavora. Ini bukan hasil `pg_dump` native; karena itu, sebelum dipakai untuk pemulihan produksi, lakukan uji restore pada project Supabase terpisah. Objek Supabase-managed dan data pengguna/transaksional tidak disertakan.
