# MAVORA â€” Phase 4 Quality Engineering & Release Readiness

**Versi aplikasi:** `1.1.1+3`
**Tanggal pembaruan status:** 17 Desember 2026
**Platform utama:** Android

Dokumen ini mencatat hasil verifikasi yang benar-benar telah dijalankan. Status *lulus* pada pengujian otomatis tidak berarti seluruh alur integrasi telah diuji pada perangkat atau terhadap layanan Supabase.

## Ringkasan status

| Area | Status | Bukti / catatan |
|---|---|---|
| Dependency resolution | Lulus | `flutter pub get` berhasil. Terdapat paket versi baru yang tidak dapat dipilih karena batas dependency saat ini. |
| Static analysis | Lulus dengan catatan | `flutter analyze` tidak melaporkan error atau warning; terdapat 7 temuan `info` karena import `package:flutter/material.dart` deprecated pada Flutter yang digunakan. |
| Automated tests | Lulus | `flutter test`: 5 tes berhasil. |
| Android debug build | Lulus | `flutter build apk --debug` berhasil. APK lokal terakhir yang terlihat berukuran 203 MB; ukuran debug bukan ukuran distribusi. |
| Android release build | Lulus dengan catatan | `flutter build apk --release --split-per-abi` berhasil membuat APK per arsitektur. Ukuran yang tercatat sekitar 18,2 MB (armeabi-v7a), 20,3 MB (arm64-v8a), dan 21,5 MB (x86_64). |
| Database schema review | Lulus secara struktural | Supabase Mavora-Dev terpantau aktif; audit menemukan 11 tabel publik dengan RLS, 2 view `security_invoker`, dan 37 migration pada ledger. |
| Runtime integration test | Belum dilakukan | Login dan operasi data melalui perangkat/emulator dengan akun pembeli dan penjual belum divalidasi secara menyeluruh. |
| Device acceptance | Belum dilakukan | Belum ada hasil penerimaan penuh pada perangkat Android fisik. |
| Release signing | Belum siap produksi | Build release saat ini masih menggunakan debug signing key. |
| Store publication | Belum siap | `applicationId` masih `com.example.mavora`; identitas unik dan keystore rilis harus disiapkan sebelum publikasi. |

## Cakupan fitur yang perlu diuji

1. Registrasi, verifikasi email kampus, login, logout, dan pemulihan password.
2. Pemuatan katalog, kategori, pencarian, detail produk, dan foto.
3. Pembuatan, pengubahan, dan penghapusan produk milik sendiri.
4. Favorit: menambah, memuat ulang, dan menghapus favorit.
5. Pembuatan toko, pencarian toko, profil toko, dan daftar produk penjual.
6. Chat antara dua akun, pesan baru, status dibaca, soft delete pesan, dan notifikasi.
7. Pembukaan tautan berbagi produk ketika aplikasi tertutup dan ketika aplikasi sudah berjalan.
8. Akses lintas akun: pengguna tidak boleh mengubah atau menghapus data milik akun lain.
9. Persistensi: data tetap benar setelah logout/login dan aplikasi dibuka ulang.

Gunakan dua akun uji dan data produk uji. Hindari menguji penghapusan pada data mahasiswa atau produk yang dipakai pengguna lain.

## Hasil audit backend yang relevan

- Flutter mengakses tabel `mahasiswa`, `profil_pengguna`, `toko`, `kategori`, `produk`, `gambar_produk`, `favorit`, `percakapan`, `pesan`, dan `notifikasi`, serta view katalog dan profil penjual.
- Fitur stok, pengikut toko, dan RPC hitungan sosial yang sudah dihapus tidak lagi direferensikan pada service Flutter yang diaudit.
- Kedua view yang digunakan memakai `security_invoker=true`.
- Izin update `pesan` di sisi database dibatasi pada kolom baca dan hapus yang digunakan aplikasi; aplikasi tidak meng-update tabel `percakapan` secara langsung.
- Audit struktur tidak menggantikan pengujian runtime, pengujian Storage, atau pengujian autentikasi pada perangkat.
- Migration dan perubahan schema dikelola pada repository backend `ys-empty/Mavora`, bukan pada repository Flutter ini.

## Catatan build dan kompatibilitas

Pada build Android, Flutter menampilkan pemberitahuan bahwa dukungan untuk Android Gradle Plugin `9.1.1` dan Kotlin Gradle Plugin `2.4.10` akan memerlukan versi yang lebih baru pada rilis Flutter mendatang. Build saat ini tetap berhasil. Rencanakan pembaruan terkontrol setelah memeriksa kompatibilitas plugin Android; jangan melakukan upgrade massal tanpa pengujian.

File APK release yang dihasilkan per arsitektur bukan tiga file yang harus dipasang sekaligus. Pilih APK yang cocok dengan arsitektur perangkat. Untuk distribusi produksi, siapkan signing config/keystore resmi di luar version control.

## Perintah verifikasi

```powershell
flutter pub get
flutter analyze
flutter test
flutter test integration_test/app_test.dart
flutter build apk --debug
flutter build apk --release --split-per-abi
```

`integration_test` harus dijalankan dengan emulator atau perangkat yang terhubung dan konfigurasi backend yang benar.

## Kriteria siap rilis

- Seluruh alur kritis lulus pada perangkat Android dengan akun uji penjual dan pembeli.
- Tidak ada error runtime yang belum ditangani pada autentikasi, katalog, Storage, chat, dan notifikasi.
- Kebijakan RLS dan Storage diverifikasi melalui pengujian lintas akun.
- Tautan berbagi dan callback autentikasi diuji pada kondisi aplikasi tertutup dan terbuka.
- `applicationId` sudah unik dan release signing memakai keystore resmi.
- Dokumentasi dan catatan rilis sesuai dengan fitur yang benar-benar tersedia.

Dokumen ini adalah catatan kesiapan rilis dan pengujian internal, bukan sertifikasi kualitas atau audit penetrasi formal.