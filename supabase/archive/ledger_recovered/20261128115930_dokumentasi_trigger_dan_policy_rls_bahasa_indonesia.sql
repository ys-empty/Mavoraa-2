
-- Dokumentasi pemicu (trigger) dan kebijakan RLS Mavora dalam Bahasa Indonesia.

DO $blok$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT * FROM (VALUES
      ('kategori','set_kategori_updated_at','Mengisi kolom diperbarui_pada secara otomatis setiap kali data kategori diperbarui.'),
      ('keranjang','set_keranjang_updated_at','Mengisi kolom diperbarui_pada secara otomatis setiap kali isi atau jumlah item keranjang diperbarui.'),
      ('laporan_produk','set_laporan_produk_updated_at','Mengisi kolom diperbarui_pada secara otomatis saat laporan produk diperbarui.'),
      ('laporan_produk','trg_notify_mavora_report_status','Mengirim notifikasi kepada pelapor ketika status laporan produk berubah. Pemicu ini terkait fitur laporan yang sedang dievaluasi untuk dihentikan.'),
      ('mahasiswa','set_mahasiswa_updated_at','Mengisi kolom diperbarui_pada secara otomatis ketika data mahasiswa diperbarui.'),
      ('mahasiswa','sync_mahasiswa_name_to_public_profile','Menyinkronkan nama mahasiswa ke nama_tampilan pada profil pengguna setelah nama mahasiswa berubah.'),
      ('notifikasi','trg_dedupe_mavora_order_notification','Mencegah pembuatan notifikasi pesanan baru yang sama secara berulang untuk penerima yang sama.'),
      ('percakapan','set_percakapan_updated_at','Mengisi kolom diperbarui_pada secara otomatis ketika ringkasan percakapan diperbarui.'),
      ('pesan','trg_handle_new_mavora_message','Setelah pesan baru tersimpan, memperbarui ringkasan percakapan dan membuat notifikasi kepada peserta percakapan lainnya.'),
      ('pesan','trg_pesan_perbarui_ringkasan_setelah_hapus','Memperbarui ringkasan percakapan serta isi notifikasi terkait setelah pesan dihapus secara lunak.'),
      ('pesan','trg_pesan_saring_kata_terlarang','Menyaring kata terlarang pada pesan baru sebelum pesan disimpan dan menolak pesan yang menjadi kosong setelah penyaringan.'),
      ('pesan','trg_pesan_validasi_hapus_sendiri','Memastikan pengirim hanya dapat menghapus pesan miliknya sendiri dan peserta lain tidak dapat mengubah isi atau penanda penghapusan.'),
      ('pesanan','set_pesanan_updated_at','Mengisi kolom diperbarui_pada secara otomatis setiap kali status atau informasi pesanan berubah.'),
      ('produk','set_produk_updated_at','Mengisi kolom diperbarui_pada secara otomatis setiap kali informasi produk diperbarui.'),
      ('produk','trg_mavora_filter_product_forbidden_words_insert','Menyaring kata terlarang pada nama dan deskripsi sebelum produk baru disimpan.'),
      ('produk','trg_mavora_filter_product_forbidden_words_update','Menyaring ulang nama dan deskripsi produk ketika kedua kolom tersebut diubah.'),
      ('produk','trg_notify_mavora_product_moderation','Mengirim notifikasi kepada pemilik produk ketika status moderasi berubah menjadi disetujui atau ditolak.'),
      ('produk','trg_produk_auto_publish','Memaksa status moderasi produk menjadi disetujui pada INSERT atau UPDATE. Perilaku ini perlu dievaluasi bersama arah moderasi otomatis tanpa admin.'),
      ('profil_pengguna','set_profil_pengguna_updated_at','Mengisi kolom diperbarui_pada secara otomatis setiap kali profil pengguna diperbarui.'),
      ('toko','set_toko_updated_at','Mengisi kolom diperbarui_pada secara otomatis setiap kali informasi toko diperbarui.'),
      ('ulasan_aplikasi','set_ulasan_aplikasi_updated_at','Mengisi kolom diperbarui_pada secara otomatis setiap kali penilaian aplikasi diperbarui.')
    ) AS daftar(tabel,nama_trigger,komentar)
  LOOP
    EXECUTE format(
      'COMMENT ON TRIGGER %I ON public.%I IS %L',
      r.nama_trigger,r.tabel,r.komentar
    );
  END LOOP;

  FOR r IN
    SELECT * FROM (VALUES
      ('detail_pesanan','detail_pesanan_select_participant','Mengizinkan pembeli, penjual yang terlibat, atau staf membaca rincian pesanan terkait.'),
      ('favorit','favorit_own_all','Mengizinkan mahasiswa aktif membaca, menambah, memperbarui, dan menghapus daftar favorit miliknya sendiri.'),
      ('gambar_produk','gambar_produk_delete_owner','Mengizinkan pemilik produk yang memiliki akun aktif menghapus metadata gambar produknya.'),
      ('gambar_produk','gambar_produk_insert_owner','Mengizinkan pemilik produk yang memiliki akun aktif menambahkan metadata gambar dengan jalur berkas sesuai ID pemilik dan produk.'),
      ('gambar_produk','gambar_produk_read_visible','Mengizinkan pembacaan gambar produk yang tersedia atau terjual, gambar milik sendiri, atau gambar yang dibaca staf.'),
      ('kata_terlarang','kata_terlarang_admin_delete','Hanya admin yang dapat menghapus entri kamus kata terlarang.'),
      ('kata_terlarang','kata_terlarang_admin_insert','Hanya admin yang dapat menambahkan entri kamus kata terlarang.'),
      ('kata_terlarang','kata_terlarang_admin_update','Hanya admin yang dapat memperbarui entri kamus kata terlarang.'),
      ('kata_terlarang','kata_terlarang_baca_admin_dan_staff','Mengizinkan admin dan staf membaca kamus kata terlarang; pengguna biasa tidak mendapat akses langsung.'),
      ('kategori','kategori_admin_delete','Hanya admin yang dapat menghapus kategori.'),
      ('kategori','kategori_admin_insert','Hanya admin yang dapat menambahkan kategori.'),
      ('kategori','kategori_admin_update','Hanya admin yang dapat memperbarui kategori.'),
      ('kategori','kategori_baca_pengguna_dan_staf','Mengizinkan mahasiswa aktif membaca kategori aktif dan admin membaca kategori apa pun.'),
      ('keranjang','keranjang_select_own','Mengizinkan mahasiswa aktif membaca hanya item keranjang miliknya sendiri.'),
      ('laporan_produk','laporan_insert_own','Mengizinkan mahasiswa aktif melaporkan produk milik pengguna lain; fitur laporan sedang dievaluasi untuk dihapus.'),
      ('laporan_produk','laporan_select_reporter_or_staff','Mengizinkan pelapor membaca laporannya sendiri dan staf membaca semua laporan.'),
      ('laporan_produk','laporan_update_staff','Hanya staf yang dapat mengubah status dan informasi penanganan laporan.'),
      ('mahasiswa','mahasiswa_select_own_or_staff','Mengizinkan mahasiswa membaca data akunnya sendiri dan staf membaca data mahasiswa untuk keperluan pengelolaan.'),
      ('mahasiswa','mahasiswa_update_own','Mengizinkan mahasiswa aktif memperbarui data miliknya sendiri tanpa dapat mengubah identitas pemilik baris.'),
      ('notifikasi','notifikasi_select_own','Mengizinkan mahasiswa aktif membaca notifikasi miliknya sendiri.'),
      ('notifikasi','notifikasi_update_own','Mengizinkan mahasiswa aktif memperbarui status baca notifikasi miliknya sendiri.'),
      ('peran_pengguna','peran_admin_delete','Hanya admin yang dapat menghapus peran pengguna.'),
      ('peran_pengguna','peran_admin_insert','Hanya admin yang dapat memberikan peran khusus kepada pengguna.'),
      ('peran_pengguna','peran_admin_update','Hanya admin yang dapat mengubah peran pengguna.'),
      ('peran_pengguna','peran_baca_admin_dan_staff','Mengizinkan admin dan staf membaca daftar peran pengguna.'),
      ('percakapan','percakapan_insert_buyer','Mengizinkan pembeli aktif membuat percakapan dengan penjual lain untuk produk yang dimiliki penjual tersebut, sudah disetujui, dan tersedia.'),
      ('percakapan','percakapan_select_participant','Mengizinkan hanya pembeli atau penjual yang menjadi peserta membaca percakapan.'),
      ('pesan','pesan_insert_sender_participant','Mengizinkan mahasiswa aktif mengirim pesan hanya sebagai dirinya sendiri pada percakapan yang diikutinya.'),
      ('pesan','pesan_select_participant','Mengizinkan peserta percakapan membaca pesan di ruang percakapan tersebut.'),
      ('pesan','pesan_update_baca_atau_hapus','Mengizinkan penerima memperbarui waktu baca dan pengirim menghapus pesan miliknya sendiri secara lunak; aturan tambahan dijaga oleh trigger.'),
      ('pesanan','pesanan_select_participant','Mengizinkan pembeli, penjual yang terlibat, atau staf membaca pesanan terkait.'),
      ('produk','produk_hapus_staff','Mengizinkan staf menghapus produk melalui operasi khusus staf; penghapusan produk milik penjual di aplikasi sebaiknya menggunakan pengarsipan agar riwayat tidak terputus.'),
      ('produk','produk_insert_own','Mengizinkan mahasiswa aktif menambahkan produk atas nama sendiri dan staf melakukan penambahan sesuai kewenangan pengelolaan.'),
      ('produk','produk_read_catalog_or_own','Mengizinkan staf membaca seluruh produk, mahasiswa aktif membaca produk katalog yang tersedia/terjual dari penjual aktif, serta membaca produk miliknya sendiri.'),
      ('produk','produk_update_own','Mengizinkan mahasiswa aktif memperbarui produk miliknya sendiri dan staf melakukan pembaruan sesuai kewenangan.'),
      ('profil_pengguna','profil_pengguna_select_active','Mengizinkan mahasiswa aktif membaca profil mahasiswa aktif dan staf membaca profil untuk keperluan pengelolaan.'),
      ('profil_pengguna','profil_pengguna_update_own','Mengizinkan mahasiswa aktif memperbarui profil miliknya dengan jalur foto profil yang dibatasi ke direktori akun sendiri.'),
      ('riwayat_stok','riwayat_stok_select_owner_or_staff','Mengizinkan pemilik riwayat stok atau staf membaca catatan perubahan stok.'),
      ('toko','toko_insert_own','Mengizinkan mahasiswa aktif membuat toko atas nama sendiri dengan jalur foto toko di direktori akun sendiri.'),
      ('toko','toko_select_active','Mengizinkan mahasiswa aktif membaca toko milik mahasiswa aktif dan staf membaca seluruh toko.'),
      ('toko','toko_update_own','Mengizinkan mahasiswa aktif memperbarui toko miliknya sendiri dengan jalur foto toko yang dibatasi ke direktori akun sendiri.'),
      ('ulasan','ulasan_insert_buyer_completed','Mengizinkan pembeli aktif memberikan ulasan setelah pesanan terkait selesai. Fitur ulasan penjual sedang dievaluasi untuk dihapus.'),
      ('ulasan','ulasan_select_active','Mengizinkan pengguna aktif dan staf membaca ulasan penjual.'),
      ('ulasan_aplikasi','ulasan_aplikasi_insert_own','Mengizinkan mahasiswa aktif mengirim penilaian aplikasi atas nama sendiri.'),
      ('ulasan_aplikasi','ulasan_aplikasi_select_own','Mengizinkan mahasiswa aktif membaca penilaian aplikasi miliknya sendiri.'),
      ('ulasan_aplikasi','ulasan_aplikasi_update_own','Mengizinkan mahasiswa aktif memperbarui penilaian aplikasi miliknya sendiri.')
    ) AS daftar(tabel,nama_policy,komentar)
  LOOP
    EXECUTE format(
      'COMMENT ON POLICY %I ON public.%I IS %L',
      r.nama_policy,r.tabel,r.komentar
    );
  END LOOP;
END
$blok$;
;
