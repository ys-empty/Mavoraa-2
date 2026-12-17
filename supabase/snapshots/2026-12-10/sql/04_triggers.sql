-- Snapshot trigger aplikasi dari database live.
-- Memerlukan schema bawaan Supabase auth dan schema aplikasi public.

-- Trigger custom pada auth.users.
CREATE TRIGGER on_auth_email_confirmed_mavora
AFTER UPDATE OF email_confirmed_at ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_auth_email_confirmation();

CREATE TRIGGER on_auth_user_created_mavora
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

-- Trigger pada tabel public.
CREATE TRIGGER set_kategori_updated_at
BEFORE UPDATE ON public.kategori
FOR EACH ROW EXECUTE FUNCTION public.set_diperbarui_pada();

CREATE TRIGGER set_mahasiswa_updated_at
BEFORE UPDATE ON public.mahasiswa
FOR EACH ROW EXECUTE FUNCTION public.set_diperbarui_pada();

CREATE TRIGGER sync_mahasiswa_name_to_public_profile
AFTER UPDATE OF nama ON public.mahasiswa
FOR EACH ROW EXECUTE FUNCTION public.sync_profile_display_name();

CREATE TRIGGER set_percakapan_updated_at
BEFORE UPDATE ON public.percakapan
FOR EACH ROW EXECUTE FUNCTION public.set_diperbarui_pada();

CREATE TRIGGER trg_handle_new_mavora_message
AFTER INSERT ON public.pesan
FOR EACH ROW EXECUTE FUNCTION public.handle_new_mavora_message();

CREATE TRIGGER trg_pesan_perbarui_ringkasan_setelah_hapus
AFTER UPDATE OF dihapus_pada ON public.pesan
FOR EACH ROW EXECUTE FUNCTION public.perbarui_ringkasan_percakapan_setelah_pesan_dihapus();

CREATE TRIGGER trg_pesan_saring_kata_terlarang
BEFORE INSERT ON public.pesan
FOR EACH ROW EXECUTE FUNCTION public.saring_kata_terlarang_pesan();

CREATE TRIGGER trg_pesan_validasi_hapus_sendiri
BEFORE UPDATE OF isi_pesan, dihapus_pada ON public.pesan
FOR EACH ROW EXECUTE FUNCTION public.atur_hapus_pesan_sendiri();

CREATE TRIGGER set_produk_updated_at
BEFORE UPDATE ON public.produk
FOR EACH ROW EXECUTE FUNCTION public.set_diperbarui_pada();

CREATE TRIGGER trg_mavora_filter_product_forbidden_words_insert
BEFORE INSERT ON public.produk
FOR EACH ROW EXECUTE FUNCTION public.mavora_filter_product_forbidden_words();

CREATE TRIGGER trg_mavora_filter_product_forbidden_words_update
BEFORE UPDATE OF nama_produk, deskripsi ON public.produk
FOR EACH ROW EXECUTE FUNCTION public.mavora_filter_product_forbidden_words();

CREATE TRIGGER set_profil_pengguna_updated_at
BEFORE UPDATE ON public.profil_pengguna
FOR EACH ROW EXECUTE FUNCTION public.set_diperbarui_pada();

CREATE TRIGGER set_toko_updated_at
BEFORE UPDATE ON public.toko
FOR EACH ROW EXECUTE FUNCTION public.set_diperbarui_pada();

-- Event trigger custom. Hanya bisa dibuat oleh role database dengan hak yang sesuai.
CREATE EVENT TRIGGER ensure_rls
ON ddl_command_end
WHEN TAG IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
EXECUTE FUNCTION public.rls_auto_enable();
