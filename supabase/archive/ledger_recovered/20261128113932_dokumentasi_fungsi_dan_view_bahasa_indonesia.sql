
-- Dokumentasi fungsi dan view Mavora dalam Bahasa Indonesia.
-- Catatan pemakaian didasarkan pada trigger, policy, dan audit kode Flutter
-- pada repositori ys-empty/Mavora branch main saat 28 November 2026.

DO $blok$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT * FROM (VALUES
      ('view_katalog_produk','View katalog yang menggabungkan data produk, kategori, profil penjual, informasi toko, dan foto utama. Memuat produk dengan status tersedia atau terjual.'),
      ('view_profil_penjual','View ringkasan profil publik mahasiswa dan informasi toko yang dimiliki, jika tersedia.'),
      ('view_rating_penjual','View agregasi jumlah ulasan dan distribusi rating penjual dari tabel ulasan. Fitur rating penjual sedang dievaluasi untuk dihentikan dari tampilan Profil.'),
      ('view_riwayat_pembelian','View ringkasan pesanan pembeli beserta jumlah item dan rincian produk dalam format JSON.'),
      ('view_riwayat_penjualan','View rincian produk yang tercatat pada pesanan milik penjual.'),
      ('view_ulasan_penjual','View daftar ulasan penjual yang dilengkapi username dan foto profil pembeli. Fitur ulasan penjual sedang dievaluasi.')
    ) AS daftar(nama_view, komentar)
  LOOP
    EXECUTE format('COMMENT ON VIEW public.%I IS %L', r.nama_view, r.komentar);
  END LOOP;

  FOR r IN
    SELECT * FROM (VALUES
      ('after_pesan_insert','Fungsi pemicu versi lama yang memperbarui ringkasan percakapan dan membuat notifikasi pesan baru. Tidak ditemukan trigger aktif yang memasangnya; fungsinya tumpang tindih dengan handle_new_mavora_message. Kandidat penghentian setelah pemeriksaan dependensi akhir.'),
      ('akun_aktif','Memeriksa apakah akun mahasiswa yang sedang login memiliki status aktif. Digunakan oleh banyak policy RLS dan fungsi server.'),
      ('catat_tampilan_produk','Menambah jumlah tampilan produk yang bukan milik pengguna aktif dan berstatus disetujui dengan status tersedia atau terjual. Tidak tampak dipanggil oleh service Flutter saat audit; perilakunya mirip increment_mavora_product_view. Kandidat penggabungan atau penghentian setelah pemanggil eksternal diperiksa.'),
      ('dedupe_mavora_order_notification','Fungsi pemicu untuk mencegah notifikasi pesanan baru yang sama dibuat lebih dari sekali bagi penerima yang sama. Terpasang pada tabel notifikasi.'),
      ('force_product_auto_publish','Fungsi pemicu yang memaksa status moderasi produk menjadi disetujui dan mengosongkan catatan moderator. Terpasang sebelum INSERT atau UPDATE produk; perlu diselaraskan karena dapat menimpa hasil moderasi manual.'),
      ('get_mavora_social_counts','Mengembalikan jumlah akun yang mengikuti dan diikuti oleh mahasiswa yang sedang login. Dipanggil oleh service Flutter untuk memuat statistik sosial.'),
      ('handle_auth_email_confirmation','Fungsi pemicu yang mengaktifkan data mahasiswa ketika email pada akun Auth berhasil dikonfirmasi.'),
      ('handle_new_auth_user','Fungsi pemicu pendaftaran Auth yang memvalidasi metadata NIM, nama, dan email kampus, lalu membuat data mahasiswa serta profil pengguna.'),
      ('handle_new_mavora_message','Fungsi pemicu setelah pesan baru yang memvalidasi keanggotaan pengirim pada percakapan, memperbarui ringkasan percakapan, dan membuat notifikasi kepada peserta lain. Terpasang pada tabel pesan.'),
      ('increment_mavora_product_view','RPC untuk menambah jumlah tampilan produk tersedia yang telah disetujui dan bukan milik pengguna yang sedang login. Dipanggil oleh service Flutter saat membuka detail produk.'),
      ('is_admin','Memeriksa apakah mahasiswa yang sedang login memiliki peran admin dan akun berstatus aktif. Digunakan pada policy RLS dan fungsi otorisasi.'),
      ('is_staff','Memeriksa apakah mahasiswa yang sedang login memiliki peran admin atau moderator dan akun berstatus aktif. Digunakan pada policy RLS serta fungsi moderasi.'),
      ('mahasiswa_aktif','Memeriksa apakah ID mahasiswa yang diberikan memiliki status akun aktif. Digunakan pada policy pembacaan data katalog dan profil.'),
      ('mavora_adjust_product_stock','RPC untuk mengubah stok produk milik pengguna yang sedang login, menjaga stok tidak negatif, memperbarui status produk bila diperlukan, dan mencatat riwayat stok. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_cart_add','RPC untuk menambahkan produk yang tersedia ke keranjang pengguna dengan pemeriksaan kepemilikan, status, dan batas stok. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_cart_remove','RPC untuk menghapus item keranjang milik pengguna yang sedang login. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_cart_set_quantity','RPC untuk mengubah jumlah item keranjang setelah memeriksa kepemilikan, ketersediaan produk, dan stok. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_checkout_cart','RPC untuk mengubah isi keranjang menjadi pesanan per penjual, mengurangi stok, membuat detail pesanan, mencatat riwayat stok, dan mengirim notifikasi pesanan baru. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_create_product','RPC alternatif untuk membuat produk setelah memeriksa akun, kategori, harga, stok, kondisi, lokasi, serta membersihkan kata terlarang. Service Flutter saat audit membuat produk melalui INSERT langsung ke tabel produk; pastikan tidak ada klien lain sebelum fungsi ini dihentikan.'),
      ('mavora_filter_product_forbidden_words','Fungsi pemicu yang membersihkan nama dan deskripsi produk dengan kamus kata terlarang. Menolak penyimpanan jika nama atau deskripsi menjadi kosong setelah penyaringan. Terpasang pada INSERT dan UPDATE produk.'),
      ('mavora_is_following','Memeriksa apakah pengguna yang sedang login mengikuti akun mahasiswa tertentu. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_sanitize_product_fields','RPC untuk menyaring nama dan deskripsi produk menggunakan kamus kata terlarang dan mengembalikan hasil dalam JSON. Tidak tampak dipanggil service Flutter maupun trigger saat audit.'),
      ('mavora_set_follow','RPC untuk menambah atau menghapus relasi mengikuti akun mahasiswa lain. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_set_report_status','RPC untuk mengubah status laporan produk oleh admin atau moderator. Sedang dievaluasi karena fitur laporan akan dihentikan sesuai spesifikasi Mavora.'),
      ('mavora_strip_forbidden_words','Fungsi bantuan yang menyaring kata atau frasa aktif dari kamus kata_terlarang dan merapikan spasi serta tanda baca. Digunakan oleh fungsi dan trigger penyaringan produk.'),
      ('mavora_update_order_status','RPC untuk memvalidasi perubahan status pesanan oleh pembeli atau penjual, mengembalikan stok pada pembatalan atau penolakan, dan mengirim notifikasi. Belum ditemukan pemanggilan dari service Flutter saat audit.'),
      ('mavora_update_product','RPC alternatif untuk mengubah produk milik pengguna, memvalidasi data, dan menyaring kata terlarang. Service Flutter saat audit memperbarui tabel produk secara langsung; pastikan tidak ada klien lain sebelum fungsi ini dihentikan.'),
      ('moderasi_produk','RPC untuk menyetujui atau menolak produk oleh admin atau moderator dan mencatat identitas serta waktu peninjauan. Perlu ditinjau ulang karena Mavora mengarah pada pemeriksaan otomatis tanpa admin.'),
      ('notify_mavora_product_moderation','Fungsi pemicu yang membuat notifikasi kepada pemilik produk ketika status moderasi berubah menjadi disetujui atau ditolak. Terpasang setelah UPDATE status_moderasi.'),
      ('notify_mavora_report_status','Fungsi pemicu yang memberi notifikasi kepada pelapor ketika status laporan berubah. Terpasang pada pembaruan status tabel laporan_produk.'),
      ('reset_product_moderation_on_edit','Fungsi pemicu lama yang mengembalikan status moderasi menjadi menunggu ketika informasi inti produk diubah. Tidak ditemukan trigger aktif yang memasangnya; perlu diperiksa bersama force_product_auto_publish sebelum dinonaktifkan.'),
      ('rls_auto_enable','Fungsi pemicu peristiwa DDL yang otomatis mengaktifkan RLS pada tabel baru di skema public. Terpasang sebagai event trigger ensure_rls.'),
      ('set_diperbarui_pada','Fungsi pemicu yang mengisi kolom diperbarui_pada dengan waktu saat ini sebelum baris diperbarui. Digunakan oleh beberapa tabel.'),
      ('sync_profile_display_name','Fungsi pemicu yang menyinkronkan nama mahasiswa ke kolom nama_tampilan pada profil pengguna setelah nama mahasiswa berubah.')
    ) AS daftar(nama_fungsi, komentar)
  LOOP
    EXECUTE format(
      'COMMENT ON FUNCTION public.%I(%s) IS %L',
      r.nama_fungsi,
      CASE r.nama_fungsi
        WHEN 'catat_tampilan_produk' THEN 'uuid'
        WHEN 'increment_mavora_product_view' THEN 'uuid'
        WHEN 'mahasiswa_aktif' THEN 'uuid'
        WHEN 'mavora_adjust_product_stock' THEN 'uuid, integer, text'
        WHEN 'mavora_cart_add' THEN 'uuid, integer'
        WHEN 'mavora_cart_remove' THEN 'uuid'
        WHEN 'mavora_cart_set_quantity' THEN 'uuid, integer'
        WHEN 'mavora_checkout_cart' THEN 'text, text'
        WHEN 'mavora_create_product' THEN 'uuid, text, text, numeric, integer, text, text'
        WHEN 'mavora_is_following' THEN 'uuid'
        WHEN 'mavora_sanitize_product_fields' THEN 'text, text'
        WHEN 'mavora_set_follow' THEN 'uuid, boolean'
        WHEN 'mavora_set_report_status' THEN 'uuid, text'
        WHEN 'mavora_strip_forbidden_words' THEN 'text'
        WHEN 'mavora_update_order_status' THEN 'uuid, text'
        WHEN 'mavora_update_product' THEN 'uuid, uuid, text, text, numeric, integer, text, text, text'
        WHEN 'moderasi_produk' THEN 'uuid, text, text'
        ELSE ''
      END,
      r.komentar
    );
  END LOOP;
END
$blok$;
;
