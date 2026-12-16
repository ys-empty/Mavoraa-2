# MAVORA – Campus Marketplace

## 📖 Deskripsi Proyek

**MAVORA** merupakan aplikasi marketplace berbasis mobile yang dikembangkan khusus untuk lingkungan mahasiswa Universitas Maritim Raja Ali Haji (UMRAH).

Aplikasi ini dirancang sebagai platform digital yang memungkinkan mahasiswa melakukan aktivitas jual beli berbagai kebutuhan dalam lingkungan kampus. Pengguna dapat menawarkan maupun mencari berbagai produk, mulai dari makanan dan minuman, fashion, elektronik, perlengkapan kuliah, hingga jasa dan kebutuhan lainnya.

MAVORA mengusung konsep transaksi **Cash on Delivery (COD)** untuk mempermudah proses transaksi secara langsung antara penjual dan pembeli.

Dengan adanya MAVORA, diharapkan tercipta ekosistem marketplace kampus yang praktis, mudah diakses, dan dapat mendukung aktivitas ekonomi mahasiswa.

## 🎯 Tujuan Pengembangan

Pengembangan aplikasi MAVORA memiliki beberapa tujuan, yaitu:

1. Menyediakan platform jual beli digital khusus mahasiswa UMRAH.
2. Mempermudah mahasiswa dalam menemukan berbagai kebutuhan sehari-hari.
3. Membantu mahasiswa memasarkan produk maupun jasa yang dimiliki.
4. Mendorong aktivitas kewirausahaan di lingkungan kampus.
5. Membangun ekosistem transaksi yang praktis melalui sistem COD.

## ✨ Fitur Aplikasi

### 1. Autentikasi Pengguna

- Registrasi akun pengguna.
- Login menggunakan akun terdaftar.
- Penggunaan identitas dan email kampus.

### 2. Beranda Marketplace

- Menampilkan berbagai produk yang tersedia.
- Menampilkan kategori produk.
- Menampilkan informasi produk dan harga.
- Menyediakan fitur pencarian produk.

### 3. Kategori Produk

MAVORA menyediakan berbagai kategori untuk mempermudah pengguna menemukan kebutuhan, antara lain:

- Elektronik
- Fashion
- Kecantikan
- Kesehatan
- Makanan & Minuman
- Buku & Alat Tulis
- Perlengkapan Kuliah
- Sewa Rumah & Kost
- Hobi & Koleksi
- Olahraga
- Otomotif
- Jasa
- Lainnya

### 4. Detail Produk

- Foto produk.
- Nama dan deskripsi produk.
- Harga produk.
- Kondisi produk.
- Informasi penjual.
- Informasi lokasi atau wilayah penjual.

### 5. Favorit

- Menyimpan produk yang disukai.
- Mempermudah pengguna menemukan kembali produk pilihan.

### 6. Jual Produk

- Menambahkan produk baru.
- Mengunggah foto produk.
- Mengisi nama, kategori, harga, dan deskripsi produk.
- Mengelola produk yang dijual.

### 7. Profil Pengguna dan Toko

- Mengelola informasi profil pengguna.
- Membuat dan mengelola toko.
- Menampilkan informasi toko dan produk penjual.

### 8. Chat

- Memfasilitasi komunikasi antara penjual dan pembeli.
- Memudahkan koordinasi terkait produk dan transaksi.

### 9. Laporan Produk

- Melaporkan produk yang dianggap bermasalah.
- Menyediakan pilihan alasan pelaporan.

### 10. Transaksi COD

- Mendukung konsep transaksi Cash on Delivery.
- Memungkinkan penjual dan pembeli melakukan kesepakatan transaksi secara langsung.

## 🛠️ Teknologi yang Digunakan

| Teknologi          | Keterangan                                  |
| ------------------ | ------------------------------------------- |
| Flutter            | Framework pengembangan aplikasi mobile      |
| Supabase           | Auth, PostgreSQL, Storage, dan Realtime backend |
| Dart               | Bahasa pemrograman                          |
| Android Studio     | Emulator dan perangkat pengembangan Android |
| Visual Studio Code | Code editor                                 |
| Git                | Version control                             |
| GitHub             | Repository dan pengelolaan source code      |

## ⚙️ Persyaratan Sistem

Sebelum menjalankan proyek MAVORA, pastikan perangkat telah memiliki:

- Flutter SDK dengan Dart 3.11 atau lebih baru.
- Dart SDK.
- Android Studio.
- Visual Studio Code.
- Git.
- Android Emulator atau perangkat Android.

## 🚀 Instalasi dan Menjalankan Proyek

Ikuti langkah-langkah berikut untuk menjalankan aplikasi MAVORA.

### 1. Clone Repository

```bash
git clone https://github.com/ys-empty/Mavora.git
```

### 2. Masuk ke Folder Proyek

```bash
cd Mavora
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Periksa Konfigurasi Flutter

```bash
flutter doctor
```

### 5. Jalankan Aplikasi

Hubungkan perangkat Android atau jalankan emulator, kemudian gunakan perintah:

```bash
flutter run
```

### 6. Build APK

Untuk menghasilkan file APK versi release, jalankan:

```bash
flutter build apk --release
```

Catatan konfigurasi Supabase, URL callback Android, alur tautan reset password, dan langkah uji autentikasi tersedia pada `MAVORA_SUPABASE_INTEGRATION.md`.

Hasil build APK dapat ditemukan pada direktori:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 📦 Download Aplikasi

Pengguna dapat mengunduh file APK MAVORA melalui bagian **Releases** pada repository GitHub ini.

**Repository:**
[https://github.com/ys-empty/Mavora](https://github.com/ys-empty/Mavora)

*Catatan: Tautan unduhan APK akan tersedia setelah file APK diunggah ke GitHub Releases.*

## 📍 Target Pengguna

Aplikasi MAVORA ditujukan untuk mahasiswa Universitas Maritim Raja Ali Haji (UMRAH), dengan cakupan lingkungan kampus Dompak dan Senggarang.

## 🔄 Status Pengembangan

**Status: In Development**

Aplikasi MAVORA masih dalam tahap pengembangan dan penyempurnaan fitur.

Integrasi Supabase pada source Flutter saat ini mencakup autentikasi, profil mahasiswa dan toko, kategori, katalog dan foto produk, produk milik sendiri, favorit, chat, notifikasi, laporan produk, penilaian aplikasi, serta ringkasan rating dan statistik sosial. Rincian teknis tersedia pada `MAVORA_SUPABASE_INTEGRATION.md` dan `MAVORA_SUPABASE_INTEGRATION_STATUS.md`.

**Status integrasi backend: menunggu penerapan migration dan validasi.** Migration SQL untuk menyelaraskan constraint email, hak akses Data API, trigger notifikasi, serta RPC terkontrol tersedia di `supabase/migrations/`. File tersebut belum dijalankan di project Supabase. Source hasil integrasi juga belum lolos `flutter analyze`, build APK, atau pengujian perangkat; validasi tersebut harus dilakukan setelah migration dan konfigurasi SMTP/redirect selesai.

Fitur keranjang/checkout, riwayat pesanan, ulasan transaksi, tindakan mengikuti pengguna, dan panel moderator belum memiliki alur UI lengkap pada source yang diterima, sehingga belum diintegrasikan sebagai fitur aplikasi.

## 👥 Tim Pengembang

MAVORA dikembangkan oleh kelompok mahasiswa Universitas Maritim Raja Ali Haji sebagai proyek pengembangan aplikasi mobile.

| No. |       Nama Anggota       |     NIM    |
| --- | ------------------------ | -----------|
| 1.  | Fikri Restu Nugraha      | 2501020109 |
| 2.  | Yazira Sartika           | 2501020103 |
| 3.  | Vika Andira Cahyaningrum | 2501020112 |
| 4.  | Zahra Amanda Dea         | 2501020118 |
| 5.  | Dara Puspitasari         | 2501020120 |
| 6.  | Bagas Arga Saputra       | 2501020044 |

### Identitas Proyek

- **Nama Proyek:** MAVORA
- **Jenis Proyek:** Aplikasi Mobile Marketplace
- **Platform:** Android
- **Framework:** Flutter
- **Bahasa Pemrograman:** Dart
- **Institusi:** Universitas Maritim Raja Ali Haji
- **Program Studi:** Teknik Informatika
- **Tahun Pengembangan:** 2026

## 📄 Lisensi

Proyek MAVORA dikembangkan untuk keperluan pembelajaran dan pengembangan aplikasi mobile.

Penggunaan, penggandaan, maupun pengembangan lebih lanjut terhadap source code ini perlu memperhatikan izin dan kesepakatan dari tim pengembang.
