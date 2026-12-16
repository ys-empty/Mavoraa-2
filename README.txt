MAVORA — patch deep link langsung ke detail produk

ISI ZIP
- main.dart: membaca deep link mavora://produk/<id> saat aplikasi dibuka atau sudah berjalan.
- AndroidManifest.xml: manifest asli; intent-filter mavora://produk sudah tersedia.
- mavora_data_service.dart: ditambah loadProductById() untuk mengambil produk dari view_katalog_produk.
- index.ts: tombol mencoba membuka aplikasi dan kembali ke preview browser jika aplikasi tidak tersedia.
- home_screen_patch.txt: perubahan yang wajib diterapkan ke lib/home_screen.dart.

LANGKAH PENERAPAN

1. Tambahkan dependency di pubspec.yaml:
   dependencies:
     app_links: ^6.4.1

   Jika bagian dependencies sudah ada, tambahkan satu baris app_links saja.
   Lalu jalankan:
   flutter pub get

2. Ganti file-file yang sesuai dari ZIP:
   main.dart                  -> lib/main.dart
   mavora_data_service.dart   -> lib/services/mavora_data_service.dart
   AndroidManifest.xml        -> android/app/src/main/AndroidManifest.xml
   index.ts                   -> file source Edge Function share-product yang saat ini dipakai.

3. Terapkan instruksi home_screen_patch.txt ke lib/home_screen.dart.
   Ini wajib karena HomeScreen perlu menunggu data produk tersedia, lalu memanggil
   bukaDetailProduk() dengan ID yang diterima.

4. Deploy ulang Supabase Edge Function share-product menggunakan cara deploy yang
   saat ini kamu pakai. Jangan pernah menaruh SUPABASE_SERVICE_ROLE_KEY di Flutter
   atau HTML.

5. Build dan install APK baru. APK lama tidak memiliki listener Dart yang diperlukan.

ALUR YANG DIHASILKAN
WhatsApp -> URL preview share-product?id=<uuid> -> tombol membuka
mavora://produk/<uuid> -> Flutter menerima ID -> HomeScreen mengambil produk
dari view_katalog_produk -> bukaDetailProduk(product).

CATATAN PENTING
- Kueri loadProductById memakai view_katalog_produk, jadi produk harus terlihat
  oleh pengguna login di katalog sesuai policy/RLS yang berlaku.
- Jika pengguna belum login, ID produk disimpan sementara; setelah login,
  HomeScreen akan membuka produk tersebut.
- Jika aplikasi tidak terpasang, halaman preview tetap dibuka di browser.
- AndroidManifest pada ZIP sudah berisi filter untuk mavora://produk.
- Worker/index.ts asli memang sudah menghasilkan appLink mavora://produk/<id>;
  perubahan pada ZIP menambahkan fallback browser yang aman.
- Pastikan project memiliki pubspec.lock yang diperbarui oleh flutter pub get.
