# MAVORA â€” Product Share Links

Dokumen ini menjelaskan alur tautan berbagi produk dari aplikasi Flutter. Kode aplikasi berada di repository `ys-empty/Mavoraa-2`; source backend terkait berada di repository terpisah `ys-empty/Mavora`.

## Alur saat ini

1. Pengguna memilih Bagikan Produk atau membuka tindakan WhatsApp pada detail produk.
2. Aplikasi menyusun URL preview HTTPS dengan ID produk, menggunakan endpoint Worker yang dikonfigurasi di `lib/home_screen.dart`:

   ```text
   https://mavora-share.mavora-fikirestu49.workers.dev/?id=<PRODUCT_UUID>
   ```

3. Halaman preview menampilkan metadata produk (termasuk metadata Open Graph untuk preview tautan) dan menyediakan deep link aplikasi:

   ```text
   mavora://produk/<PRODUCT_UUID>
   ```

4. Android meneruskan deep link ke aplikasi melalui intent filter di `android/app/src/main/AndroidManifest.xml`. Flutter menerima link melalui `app_links`, lalu mencari produk dari data katalog yang dapat diakses pengguna.
5. Tautan produk memerlukan UUID produk yang valid dan produk harus masih dapat ditemukan oleh akun yang sedang login sesuai aturan akses database.

Callback autentikasi menggunakan skema berbeda:

```text
mavora://auth-callback
```

## Kepemilikan backend

- Endpoint preview HTTPS/Worker bukan service yang dijalankan dari folder Flutter.
- Source Edge Function `share-product` yang terkait disimpan di [repository backend](https://github.com/ys-empty/Mavora/tree/main/supabase/functions/share-product).
- Deployment Worker/Edge Function, environment variable server, dan secret dikelola pada environment backend. Jangan menaruh `SUPABASE_SERVICE_ROLE_KEY` di source Flutter, APK, atau repository aplikasi.
- Jangan menjalankan Supabase CLI migration/deploy dari repository Flutter ini. Gunakan repository backend dan prosedur deployment yang sesuai untuk service yang memang akan diperbarui.

## Pengujian tautan

1. Gunakan ID produk uji yang masih tersedia.
2. Buka URL preview HTTPS di browser dan pastikan data serta foto produk tampil.
3. Kirim URL tersebut melalui WhatsApp dan periksa preview tautannya.
4. Pada Android dengan aplikasi terpasang, tekan tombol untuk membuka MAVORA.
5. Uji dalam dua kondisi: aplikasi tertutup (cold start) dan aplikasi sudah berjalan (warm start).
6. Pastikan pengguna login dapat membuka detail produk. Uji juga kondisi produk tidak ditemukan atau pengguna belum login.
7. Pastikan halaman preview tetap dapat dibuka di browser ketika aplikasi tidak terpasang.

WhatsApp dapat menyimpan cache preview tautan. Perubahan metadata mungkin tidak langsung terlihat pada percobaan berikutnya.

## Batasan

- Link produk menggunakan skema aplikasi `mavora://produk/...`; pengujian pada perangkat Android tetap diperlukan.
- Akses detail produk tunduk pada autentikasi dan RLS katalog.
- Berbagi foto melalui share sheet dan preview foto dari metadata tautan merupakan dua mekanisme berbeda.
- Dokumen ini tidak menyimpan kredensial deployment. Semua secret harus disimpan di environment backend.