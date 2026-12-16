# MAVORA â€” Marketplace Mahasiswa UMRAH

MAVORA adalah aplikasi marketplace mobile untuk lingkungan mahasiswa Universitas Maritim Raja Ali Haji (UMRAH). Aplikasi membantu mahasiswa menemukan produk, mengelola toko dan barang yang dijual, menyimpan produk favorit, serta berkomunikasi dengan penjual.

**Repository ini khusus untuk aplikasi Flutter.** Source code backend, migration SQL, Edge Functions, audit, dan snapshot database dikelola secara terpisah pada [ys-empty/Mavora](https://github.com/ys-empty/Mavora).

## Fitur aplikasi

- **Autentikasi:** registrasi dan login menggunakan NIM serta email kampus, verifikasi email, pemulihan password, dan pemeriksaan status akun.
- **Katalog:** daftar produk, kategori, pencarian dan penyaringan produk, detail produk, foto, harga, kondisi, dan informasi penjual.
- **Toko:** membuat dan mengelola profil toko, mencari toko mahasiswa, melihat profil toko, dan melihat produk penjual.
- **Pengelolaan produk:** menambah, mengubah, dan menghapus produk milik sendiri; mengunggah foto; harga minimum Rp1.000; status produk `tersedia` atau `terjual`.
- **Favorit:** menyimpan dan menghapus produk favorit.
- **Chat:** percakapan teks antara pembeli dan penjual, status pesan dibaca, dan penghapusan lunak untuk pesan milik sendiri.
- **Notifikasi:** pemberitahuan aktivitas, termasuk pesan baru.
- **Profil dan panduan:** pengelolaan profil pengguna, profil toko, dan panduan pengguna.
- **Kontak dan berbagi:** membuka WhatsApp penjual serta membagikan tautan produk yang dapat membuka aplikasi melalui deep link Android.
- **Lokasi COD:** informasi lokasi serah-terima digunakan untuk membantu penjual dan pembeli berkoordinasi. Aplikasi tidak menyediakan checkout atau pemrosesan pembayaran.

Fitur laporan produk, rating/ulasan penjual, pengikut toko, pencatatan stok, keranjang, checkout, dan riwayat pesanan bukan bagian dari fungsi aplikasi saat ini.

## Teknologi

| Teknologi | Penggunaan |
|---|---|
| Flutter dan Dart | Aplikasi mobile |
| Supabase Auth | Autentikasi akun |
| Supabase PostgreSQL | Data aplikasi melalui API Supabase |
| Supabase Storage | Foto profil, toko, dan produk |
| Supabase Realtime | Pembaruan data percakapan/notifikasi yang didukung aplikasi |
| `app_links` | Penerimaan deep link aplikasi |
| Git dan GitHub | Version control dan kolaborasi |

## Struktur repository

- `lib/` â€” layar, service, dan logika aplikasi Flutter.
- `assets/` â€” gambar dan aset aplikasi.
- `android/` â€” konfigurasi dan resource Android.
- `ios/`, `macos/`, `windows/`, `linux/` â€” konfigurasi platform Flutter.
- `test/` â€” unit test dan widget test.
- `integration_test/` â€” pengujian yang dijalankan pada perangkat/emulator.
- `docs/` â€” dokumentasi aplikasi, pengujian, keamanan, dan tautan berbagi.

Folder build seperti `build/` dan cache lokal tidak perlu dimasukkan ke Git.

## Persyaratan pengembangan

- Flutter SDK yang memenuhi batas SDK pada `pubspec.yaml`.
- Android Studio dan Android SDK untuk membangun APK Android.
- Git.
- Koneksi internet untuk mengakses layanan Supabase.

Periksa versi SDK dan konfigurasi lokal:

```powershell
flutter doctor
flutter --version
```

## Menjalankan aplikasi

Clone repository aplikasi yang benar:

```powershell
git clone https://github.com/ys-empty/Mavoraa-2.git
cd Mavoraa-2
flutter pub get
flutter run
```

Konfigurasi URL Supabase dan publishable key berada di `lib/core/mavora_supabase.dart`. Aplikasi menggunakan publishable key untuk akses client dan mengandalkan kebijakan RLS database. Jangan pernah memasukkan `service_role` key atau secret backend ke aplikasi Flutter, APK, maupun repository ini.

## Pemeriksaan dan pengujian

```powershell
flutter analyze
flutter test
```

Pengujian integrasi memerlukan perangkat Android atau emulator yang terhubung:

```powershell
flutter test integration_test/app_test.dart
```

Pengujian otomatis lokal terakhir yang tercatat: 5 tes pada `flutter test` lulus. `flutter analyze` menghasilkan 7 temuan bertipe `info` terkait deprecation import `package:flutter/material.dart`; tidak ada error atau warning pada hasil tersebut. Integration test pada perangkat dan pengujian runtime terhadap akun Supabase masih perlu dilakukan.

## Build APK Android

APK debug untuk pengujian:

```powershell
flutter build apk --debug
```

APK release terpisah berdasarkan arsitektur:

```powershell
flutter build apk --release --split-per-abi
```

Hasil build tersedia di:

```text
build/app/outputs/flutter-apk/
```

APK debug berukuran besar karena ditujukan untuk debugging dan bukan paket distribusi. Untuk distribusi internal gunakan APK release sesuai arsitektur perangkat. Sebelum rilis publik, konfigurasi signing release dengan keystore resmi dan ganti `applicationId` contoh `com.example.mavora` menjadi ID aplikasi yang unik. Konfigurasi release saat ini masih menggunakan debug signing key dan belum siap untuk Play Store.

## Backend dan database

Repository backend resmi: [https://github.com/ys-empty/Mavora](https://github.com/ys-empty/Mavora).

Repository backend tersebut menjadi sumber kebenaran untuk schema PostgreSQL, migration, RLS, trigger, Storage policy, dan Edge Function. Jangan menjalankan `supabase db push` atau mengelola migration database dari repository Flutter ini. Perubahan database harus ditinjau dan dikelola pada repository backend.

## Identitas proyek

- **Nama:** MAVORA
- **Jenis:** Aplikasi mobile marketplace mahasiswa
- **Platform utama:** Android
- **Institusi:** Universitas Maritim Raja Ali Haji (UMRAH)
- **Program studi:** Teknik Informatika
- **Versi aplikasi saat dokumentasi ini diperbarui:** `1.1.1+3`
- **Tahun pengembangan:** 2026

## Tim pengembang

| No. | Nama | NIM |
|---:|---|---:|
| 1 | Fikri Restu Nugraha | 2501020109 |
| 2 | Yazira Sartika | 2501020103 |
| 3 | Vika Andira Cahyaningrum | 2501020112 |
| 4 | Zahra Amanda Dea | 2501020118 |
| 5 | Dara Puspitasari | 2501020120 |
| 6 | Bagas Arga Saputra | 2501020044 |

## Lisensi

Proyek dikembangkan untuk keperluan pembelajaran dan pengembangan aplikasi mobile. Penggunaan dan pengembangan lebih lanjut perlu memperhatikan kesepakatan tim pengembang.