# Arsip migration lama MAVORA

File `.sql` pada folder ini disimpan untuk menjaga jejak historis Git dan audit.
File arsip **bukan migration aktif**, tidak boleh dipindahkan kembali ke
`supabase/migrations/`, dan tidak boleh dijalankan pada project Mavora-Dev saat ini
kecuali setelah audit kompatibilitas dan persetujuan perubahan terpisah.

## File legacy yang telah ditemukan

- `20261119000100_mavora_client_permissions_and_student_email.sql`: sudah berada
  di arsip pada `main`; tidak tercatat pada migration ledger live dan mengacu pada
  schema lama.
- `20261211_product_listing_guard.sql`: file ekstra pada `main`, tidak tercatat pada
  migration ledger live; definisi view-nya masih menggunakan kolom `produk.stok`
  yang sudah tidak ada pada schema live. File juga menyimpan daftar kata terlarang
  hard-coded, bukan menggunakan tabel referensi `kata_terlarang`.

Pengarsipan dilakukan agar file tetap tersedia untuk pemeriksaan historis tanpa
terbaca sebagai migration yang harus diterapkan oleh Supabase CLI.
