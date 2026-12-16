# MAVORA RC 1.1.1

## Perbaikan berdasarkan umpan balik UI
- Profil toko penjual kini berupa halaman profil utuh dengan nama toko, username, jumlah pengikut, jumlah toko yang diikuti, dan produk tersedia.
- Tombol Ikuti/Mengikuti memperbarui jumlah pengikut secara langsung dan mengembalikan status jika penyimpanan gagal.
- Chat ke produk milik akun sendiri menampilkan pemberitahuan yang ramah, bukan teks `FormatException`.
- Daftar Favorit di Profil menampilkan thumbnail foto produk.
- Bagikan Produk mengirim foto produk bersama nama, harga, dan tautan MAVORA melalui menu berbagi perangkat.
- Pesan WhatsApp menggunakan format baris normal, sapaan “Halo kak”, harga, dan tautan produk.

## Batasan yang perlu diketahui
- WhatsApp `wa.me` tidak mendukung lampiran foto secara langsung. Untuk mengirim foto beserta tautan, gunakan tombol Bagikan Produk lalu pilih WhatsApp dan percakapan tujuan.
- Tautan `mavora://produk/<id>` sudah didaftarkan sebagai intent Android. Penanganan navigasi menuju detail produk dari tautan tersebut perlu diuji pada perangkat dan diselesaikan pada integrasi deep-link aplikasi.
- Pengujian `flutter analyze`, `flutter test`, dan build APK belum dijalankan di lingkungan ini karena Flutter SDK tidak tersedia.
