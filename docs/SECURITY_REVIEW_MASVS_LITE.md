# MAVORA â€” Security Review (MASVS-lite)

**Tanggal pembaruan:** 17 Desember 2026
**Ruang lingkup:** tinjauan source Flutter dan pemeriksaan struktur/policy Supabase Mavora-Dev. Dokumen ini bukan sertifikasi OWASP MASVS atau hasil penetration test.

## Kontrol yang diperiksa

### Autentikasi dan sesi

- Flutter memakai Supabase Auth.
- Identitas login berbasis NIM dipetakan ke email kampus dengan pola `NIM@student.umrah.ac.id`.
- Service memeriksa keberadaan data mahasiswa dan status akun `aktif` sebelum mengizinkan pengguna masuk ke area aplikasi.
- Alur reset password menggunakan callback aplikasi `mavora://auth-callback`.

### Kunci dan konfigurasi client

- Aplikasi memakai URL project dan publishable key melalui `lib/core/mavora_supabase.dart`.
- Publishable key merupakan kunci client dan tetap harus dilindungi oleh RLS serta aturan akses database.
- `service_role` key, secret Edge Function, dan kredensial signing tidak boleh dimasukkan ke Flutter, APK, atau Git.
- Konfigurasi secret server hanya dikelola pada repository/backend environment.

### Database dan otorisasi

- Audit project Mavora-Dev menemukan 11 tabel publik dan seluruhnya mengaktifkan RLS.
- View `view_katalog_produk` dan `view_profil_penjual` menggunakan `security_invoker=true`.
- Penghapusan produk dibatasi berdasarkan ID produk dan pemilik yang sedang login; policy database juga membatasi operasi kepada pemilik akun aktif.
- Flutter memperbarui `pesan.dibaca_pada` untuk menandai pesan dibaca dan `pesan.dihapus_pada` untuk menghapus pesan sendiri. Trigger database memvalidasi serta mengubah isi pesan menjadi penanda penghapusan.
- Pengiriman pesan dilakukan dengan INSERT ke `pesan`; trigger database mengurus ringkasan percakapan dan notifikasi. Client tidak melakukan UPDATE langsung ke tabel `percakapan`.
- Penyaringan kata terlarang diterapkan pada sisi database untuk pesan dan produk sesuai trigger yang terpasang.

### Supabase Storage dan penghapusan produk

- Foto disimpan pada bucket `mavora-public`; database menyimpan path objek pada tabel gambar/profil/toko.
- Kebijakan penghapusan objek foto produk mensyaratkan baris produk pemilik masih ada. Karena itu, Flutter berupaya menghapus objek foto sebelum menghapus baris produk.
- Ketika produk memiliki percakapan, kode mempertahankan foto utama agar path yang disimpan oleh trigger snapshot tetap dapat digunakan.
- Operasi Storage dan penghapusan baris database bukan satu transaksi atomik. Kegagalan di tengah proses dapat memerlukan pemeriksaan atau pembersihan manual; skenario ini harus diuji sebelum rilis.

## Pengujian yang masih diperlukan

- Uji login, verifikasi email, reset password, akun ditangguhkan/diblokir, dan logout.
- Uji akses sebagai pemilik dan non-pemilik untuk produk, foto, profil, toko, favorit, percakapan, pesan, dan notifikasi.
- Uji penghapusan produk yang memiliki percakapan serta verifikasi snapshot dan foto utama.
- Uji penghapusan pesan sendiri dan pastikan pengguna lain tidak dapat mengubah isi pesan.
- Uji penolakan kata terlarang dari client dan validasi sisi database.
- Uji deep link dan halaman preview berbagi produk.
- Periksa log runtime dan kegagalan Storage pada perangkat Android.

## Batasan hasil review

Pemeriksaan schema, fungsi, trigger, dan policy yang dilakukan merupakan tinjauan statis/konfigurasi terhadap project yang diaudit. Belum ada hasil penuh pengujian lintas akun pada perangkat fisik, penetration test, threat modeling formal, atau verifikasi semua jalur jaringan. Jangan menyatakan aplikasi telah tersertifikasi MASVS berdasarkan dokumen ini.

Perubahan database tetap dikelola pada repository backend [ys-empty/Mavora](https://github.com/ys-empty/Mavora). Repository Flutter ini tidak menyimpan migration atau snapshot database.