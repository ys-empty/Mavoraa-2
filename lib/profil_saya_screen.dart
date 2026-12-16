import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'profil_toko_screen.dart';
import 'core/mavora_image.dart';

const Color profilBlue = Color(0xFF0875E8);
const Color profilLightBlue = Color(0xFFDCEEFF);

class ProfilSayaScreen extends StatefulWidget {
  final List<Map<String, dynamic>> products;
  final List<Map<String, dynamic>> favoriteProducts;
  final Function(Map<String, dynamic>)? onOpenFavorite;
  final Function(Map<String, dynamic>)? onOpenProduct;
  final VoidCallback? onLogout;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>)? onProfileChanged;
  final Map<String, dynamic>? sellerProfile;
  final Map<String, dynamic>? profileData;

  const ProfilSayaScreen({
    super.key,
    this.products = const [],
    this.favoriteProducts = const [],
    this.onOpenFavorite,
    this.onOpenProduct,
    this.onLogout,
    this.onProfileChanged,
    this.sellerProfile,
    this.profileData,
  });

  @override
  State<ProfilSayaScreen> createState() => _ProfilSayaScreenState();
}

class _ProfilSayaScreenState extends State<ProfilSayaScreen> {
  final ImagePicker picker = ImagePicker();

  File? fotoProfil;
  String? fotoProfilUrl;
  String fotoProfilStoragePath = '';

  String nama = 'Nama Mahasiswa';
  String username = '@username';
  String bio = 'Belum ada bio profil.';
  String whatsapp = '';
  String whatsappToko = '';
  String fotoTokoPath = '';
  String? fotoTokoUrl;
  String namaToko = '';
  String alamatToko = '';
  String bioToko = '';
  double? latitudeToko;
  double? longitudeToko;
  bool sudahPunyaToko = false;
  String bergabung = 'November 2026';

  int get jumlahProduk => widget.products.length;
  int get jumlahTerjual =>
      widget.products.where((product) => product['status'] == 'Terjual').length;

  int get jumlahProdukAktif =>
      widget.products.where((product) => product['status'] == 'Tersedia').length;

  @override
  void initState() {
    super.initState();
    _applySellerProfile(widget.sellerProfile);
    _applyPersonalProfile(widget.profileData);
  }



  @override
  void didUpdateWidget(covariant ProfilSayaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sellerProfile != widget.sellerProfile) {
      _applySellerProfile(widget.sellerProfile);
    }
    if (oldWidget.profileData != widget.profileData) {
      _applyPersonalProfile(widget.profileData);
    }
  }

  void _applyPersonalProfile(Map<String, dynamic>? profile) {
    if (profile == null || profile.isEmpty) return;
    nama = profile['nama']?.toString() ?? nama;
    username = profile['username']?.toString() ?? username;
    bio = profile['bio']?.toString() ?? bio;
    whatsapp = profile['whatsapp']?.toString() ?? whatsapp;
    fotoProfilUrl = profile['fotoProfil']?.toString();
    fotoProfilStoragePath = profile['fotoProfilPath']?.toString() ?? '';
    final created = DateTime.tryParse(profile['bergabung']?.toString() ?? '');
    if (created != null) {
      bergabung = '${_monthName(created.month)} ${created.year}';
    }
  }

  String _monthName(int month) {
    const months = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    return months[month - 1];
  }

  void _applySellerProfile(Map<String, dynamic>? profile) {
    if (profile == null || profile.isEmpty) return;
    sudahPunyaToko = true;
    namaToko = profile['namaToko']?.toString() ?? namaToko;
    alamatToko = profile['alamat']?.toString() ?? alamatToko;
    bioToko = profile['bio']?.toString() ?? bioToko;
    whatsappToko = profile['whatsapp']?.toString() ?? whatsappToko;
    fotoTokoPath = profile['fotoTokoPath']?.toString() ?? fotoTokoPath;
    fotoTokoUrl = profile['fotoToko']?.toString();
    latitudeToko = (profile['latitude'] as num?)?.toDouble() ?? latitudeToko;
    longitudeToko = (profile['longitude'] as num?)?.toDouble() ?? longitudeToko;
  }

  Future<void> pilihFoto() async {
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1000,
    );

    if (image == null || !mounted) return;

    try {
      final saved = widget.onProfileChanged == null
          ? <String, dynamic>{
              'nama': nama,
              'username': username,
              'bio': bio,
              'whatsapp': whatsapp,
              'fotoPath': image.path,
              'fotoProfilPath': fotoProfilStoragePath,
            }
          : await widget.onProfileChanged!({
              'nama': nama,
              'username': username,
              'bio': bio,
              'whatsapp': whatsapp,
              'fotoPath': image.path,
              'fotoProfilPath': fotoProfilStoragePath,
            });
      if (!mounted) return;
      setState(() {
        fotoProfil = null;
        fotoProfilUrl = saved['fotoProfil']?.toString();
        fotoProfilStoragePath = saved['fotoProfilPath']?.toString() ?? '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => fotoProfil = File(image.path));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Foto profil gagal disimpan: $error')),
      );
    }
  }

  Future<void> editProfil() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilAkunPage(
          nama: nama,
          username: username,
          bio: bio,
          whatsapp: whatsapp,
          fotoPath: fotoProfilUrl,
          fotoStoragePath: fotoProfilStoragePath,
        ),
      ),
    );

    if (result == null || !mounted) return;

    try {
      final saved = widget.onProfileChanged == null
          ? result
          : await widget.onProfileChanged!(result);
      if (!mounted) return;
      setState(() {
        nama = saved['nama']?.toString() ?? result['nama'].toString();
        username = saved['username']?.toString() ?? result['username'].toString();
        bio = saved['bio']?.toString() ?? result['bio'].toString();
        whatsapp = saved['whatsapp']?.toString() ?? result['whatsapp'].toString();
        fotoProfilUrl = saved['fotoProfil']?.toString();
        fotoProfilStoragePath = saved['fotoProfilPath']?.toString() ?? fotoProfilStoragePath;
        final localPath = result['fotoPath']?.toString() ?? '';
        fotoProfil = localPath.isNotEmpty && !localPath.startsWith('http') ? File(localPath) : null;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan profil: $error')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil berhasil diperbarui.')),
    );
  }

  Future<void> bukaTokoSaya() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfilTokoScreen(
          initialData: sudahPunyaToko
              ? {
                  'namaToko': namaToko,
                  'username': widget.sellerProfile?['username'] ?? '',
                  'alamat': alamatToko,
                  'bio': bioToko,
                  'whatsapp': whatsappToko,
                  'fotoToko': fotoTokoUrl ?? '',
                  'fotoTokoPath': fotoTokoPath,
                  'latitude': latitudeToko,
                  'longitude': longitudeToko,
                }
              : null,
        ),
      ),
    );
    if (result == null || !mounted) return;

    try {
      final saved = widget.onProfileChanged == null
          ? result
          : await widget.onProfileChanged!({...result, 'sudahPunyaToko': true});
      if (!mounted) return;
      setState(() {
        sudahPunyaToko = true;
        namaToko = saved['namaToko']?.toString() ?? '';
        alamatToko = saved['alamat']?.toString() ?? '';
        bioToko = saved['bio']?.toString() ?? '';
        whatsappToko = saved['whatsapp']?.toString() ?? whatsappToko;
        fotoTokoPath = saved['fotoTokoPath']?.toString() ?? '';
        fotoTokoUrl = saved['fotoToko']?.toString();
        latitudeToko = (saved['latitude'] as num?)?.toDouble();
        longitudeToko = (saved['longitude'] as num?)?.toDouble();
      });
      } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan toko: $error')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text(
              'Toko berhasil dibuat. Kamu sekarang bisa mulai berjualan!')),
    );
  }

  void bukaMenuProfil() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _menuItem(
                Icons.person_outline,
                'Edit Profil',
                'Perbarui informasi akun pribadi',
                () {
                  Navigator.pop(sheetContext);
                  editProfil();
                },
              ),
              const SizedBox(height: 10),
              _menuItem(
                Icons.store_outlined,
                sudahPunyaToko ? 'Toko Saya' : 'Mulai Berjualan',
                sudahPunyaToko
                    ? 'Lihat informasi toko kamu'
                    : 'Buat toko untuk mulai berjualan di MAVORA',
                () {
                  Navigator.pop(sheetContext);
                  bukaTokoSaya();
                },
              ),
              const SizedBox(height: 10),
              _menuItem(Icons.menu_book_outlined, 'Panduan Pengguna', 'Pelajari cara menggunakan MAVORA', () {
                Navigator.pop(sheetContext);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const UserGuidePage()));
              }),
              const SizedBox(height: 10),
              _menuItem(
                Icons.logout,
                'Keluar Akun',
                'Keluar dari akun MAVORA',
                () {
                  Navigator.pop(sheetContext);
                  bukaDialogLogout();
                },
                danger: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    final color = danger ? Colors.red : profilBlue;
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: const Color(0xFFF7FAFE),
      leading: CircleAvatar(
        backgroundColor: danger ? const Color(0xFFFFEEEE) : profilLightBlue,
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
      trailing: const Icon(Icons.chevron_right),
    );
  }

  void bukaDialogLogout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.logout, color: Colors.red),
            SizedBox(width: 10),
            Text('Keluar Akun'),
          ],
        ),
        content: const Text(
          'Sesi akun akan diakhiri dan Anda perlu login kembali. Yakin ingin keluar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onLogout?.call();
            },
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFE),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Profil Saya',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            onPressed: bukaMenuProfil,
            icon: const Icon(Icons.menu, color: profilBlue),
            tooltip: 'Menu Profil',
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
        children: [
          _buildProfileHeader(),
          const SizedBox(height: 14),
          if (sudahPunyaToko) _buildSellerView() else _buildBuyerView(),
          const SizedBox(height: 20),
          _buildFavorites(),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    final tampilNama =
        sudahPunyaToko && namaToko.trim().isNotEmpty ? namaToko : nama;
    final tampilUsername = sudahPunyaToko &&
            (widget.sellerProfile?['username']?.toString().isNotEmpty ?? false)
        ? widget.sellerProfile!['username'].toString()
        : username;
    final tampilBio =
        sudahPunyaToko && bioToko.trim().isNotEmpty ? bioToko : bio;
    final tokoPhoto = (fotoTokoUrl ?? '').trim().isNotEmpty
        ? mavoraImageProvider(fotoTokoUrl!)
        : null;
    final personalPhoto = fotoProfil != null
        ? FileImage(fotoProfil!)
        : ((fotoProfilUrl ?? '').isNotEmpty ? mavoraImageProvider(fotoProfilUrl!) : null);
    final ImageProvider? tampilFoto =
        sudahPunyaToko ? tokoPhoto : personalPhoto;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: profilLightBlue,
                backgroundImage: tampilFoto,
                child: tampilFoto == null
                    ? Icon(
                        sudahPunyaToko ? Icons.storefront : Icons.person,
                        color: profilBlue,
                        size: 53,
                      )
                    : null,
              ),
              if (!sudahPunyaToko)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: InkWell(
                    onTap: pilihFoto,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: profilBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            tampilNama,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          if (tampilUsername.trim().isNotEmpty)
            Text(
              tampilUsername,
              style: const TextStyle(color: profilBlue, fontSize: 13),
            ),
          const SizedBox(height: 9),
          Text(
            tampilBio,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
              height: 1.5,
            ),
          ),
          if (sudahPunyaToko && alamatToko.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.location_on_outlined,
                    color: Colors.grey, size: 15),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    alamatToko,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (!sudahPunyaToko)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.calendar_month_outlined,
                    color: Colors.grey, size: 15),
                const SizedBox(width: 5),
                Text(
                  'Bergabung sejak $bergabung',
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: sudahPunyaToko ? bukaTokoSaya : editProfil,
            icon: Icon(
              sudahPunyaToko ? Icons.storefront_outlined : Icons.edit_outlined,
              size: 16,
            ),
            label: Text(sudahPunyaToko ? 'Kelola Toko' : 'Edit Profil'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF26384A),
              side: BorderSide(color: Colors.grey.shade400),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuyerView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.shopping_bag_outlined,
                      color: profilBlue, size: 21),
                  SizedBox(width: 10),
                  Text(
                    'Aktivitas Pembeli',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Riwayat pembelian dan transaksi yang kamu lakukan akan tampil di sini.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Divider(color: Colors.grey.shade300),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    color: Colors.blueGrey.shade400,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Belum ada riwayat transaksi.',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F0FF),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.storefront_outlined, color: profilBlue, size: 21),
                  SizedBox(width: 10),
                  Text(
                    'Ingin mulai berjualan?',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Buat toko terlebih dahulu agar kamu bisa memasang produk dan menerima pembeli.',
                style: TextStyle(fontSize: 11, height: 1.5),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                height: 43,
                child: ElevatedButton.icon(
                  onPressed: bukaTokoSaya,
                  icon: const Icon(Icons.storefront, size: 17),
                  label: const Text(
                    'Mulai Berjualan',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: profilBlue,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSellerView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),
        const Text(
          'Aktivitas Saya',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 19),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Row(
            children: [
              _activityStat(
                Icons.inventory_2_outlined,
                'Aktif',
                jumlahProdukAktif.toString(),
              ),
              _verticalDivider(),
              _activityStat(
                Icons.shopping_bag_outlined,
                'Terjual',
                jumlahTerjual.toString(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 23),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Produk Saya',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            Text(
              '$jumlahProduk produk',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildProducts(),
      ],
    );
  }

  Widget _buildFavorites() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Favorit Saya', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 10),
        if (widget.favoriteProducts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: const Text('Produk favorit yang kamu simpan akan muncul di sini.', style: TextStyle(color: Colors.grey)),
          )
        else
          ...widget.favoriteProducts.map((product) {
            final images = product['images'] as List? ?? const [];
            final imagePath = images.isNotEmpty ? images.first.toString() : '';
            return Card(
              color: Colors.white,
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 62,
                    height: 62,
                    child: imagePath.isEmpty
                        ? const ColoredBox(color: profilLightBlue, child: Icon(Icons.shopping_bag_outlined, color: profilBlue))
                        : Image(
                            image: mavoraImageProvider(imagePath),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(color: profilLightBlue, child: Icon(Icons.shopping_bag_outlined, color: profilBlue)),
                          ),
                  ),
                ),
                title: Text(product['name']?.toString() ?? 'Produk', maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(product['price']?.toString() ?? ''),
                trailing: const Icon(Icons.favorite, color: Colors.pink),
                onTap: widget.onOpenFavorite == null ? null : () => widget.onOpenFavorite!(product),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildProducts() {
    if (widget.products.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 28,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: profilBlue.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum Ada Produk',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Produk yang kamu jual akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: widget.products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        final product = widget.products[index];
        final images = product['images'] as List<dynamic>? ?? [];
        final isSold = product['status'] == 'Terjual';
        return InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: widget.onOpenProduct == null
              ? null
              : () => widget.onOpenProduct!(product),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.shade200),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (images.isNotEmpty)
                        Image(
                          image: mavoraImageProvider(images.first.toString()),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: profilLightBlue,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: profilBlue,
                              size: 48,
                            ),
                          ),
                        )
                      else
                        Container(
                          color:
                              (product['color'] as Color?) ?? profilLightBlue,
                          child: Icon(
                            product['icon'] as IconData? ??
                                Icons.shopping_bag_outlined,
                            color: profilBlue,
                            size: 55,
                          ),
                        ),
                      if (isSold)
                        Container(
                          color: Colors.black26,
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'TERJUAL',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          product['name']?.toString() ?? 'Tanpa nama',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          product['price']?.toString() ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: profilBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                product['region']?.toString() ?? '-',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _activityStat(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: profilBlue, size: 23),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(height: 38, width: 1, color: Colors.grey.shade200);
  }
}

class EditProfilAkunPage extends StatefulWidget {
  final String nama;
  final String username;
  final String bio;
  final String whatsapp;
  final String? fotoPath;
  final String? fotoStoragePath;

  const EditProfilAkunPage({
    super.key,
    required this.nama,
    required this.username,
    required this.bio,
    required this.whatsapp,
    this.fotoPath,
    this.fotoStoragePath,
  });

  @override
  State<EditProfilAkunPage> createState() => _EditProfilAkunPageState();
}

class _EditProfilAkunPageState extends State<EditProfilAkunPage> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _namaController;
  late final TextEditingController _usernameController;
  late final TextEditingController _bioController;
  late final TextEditingController _whatsappController;
  File? _foto;
  String? _fotoUrl;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.nama);
    _usernameController = TextEditingController(text: widget.username);
    _bioController = TextEditingController(text: widget.bio);
    _whatsappController = TextEditingController(text: widget.whatsapp);
    if (widget.fotoPath != null && widget.fotoPath!.isNotEmpty) {
      if (widget.fotoPath!.startsWith('http')) {
        _fotoUrl = widget.fotoPath;
      } else {
        _foto = File(widget.fotoPath!);
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1000,
    );
    if (image != null && mounted) setState(() => _foto = File(image.path));
  }

  InputDecoration _decoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: profilBlue),
      filled: true,
      fillColor: const Color(0xFFF7FAFE),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: profilBlue, width: 1.5),
      ),
    );
  }

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, dynamic>{
      'nama': _namaController.text.trim(),
      'username': _usernameController.text.trim(),
      'bio': _bioController.text.trim(),
      'whatsapp': _whatsappController.text.trim(),
      'fotoPath': _foto?.path ?? _fotoUrl,
      'fotoProfilPath': widget.fotoStoragePath ?? '',
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFE),
      appBar: AppBar(
        title: const Text('Edit Profil'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          TextButton(onPressed: _simpan, child: const Text('Simpan')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: GestureDetector(
                onTap: _pilihFoto,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: profilLightBlue,
                      backgroundImage: _foto != null
                          ? FileImage(_foto!)
                          : ((_fotoUrl ?? '').isNotEmpty ? mavoraImageProvider(_fotoUrl!) : null),
                      child: _foto == null && (_fotoUrl ?? '').isEmpty
                          ? const Icon(Icons.person,
                              color: profilBlue, size: 42)
                          : null,
                    ),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: profilBlue,
                        child: Icon(Icons.camera_alt,
                            size: 17, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _namaController,
              decoration: _decoration('Nama Lengkap', Icons.person_outline),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Nama lengkap wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _usernameController,
              decoration: _decoration('Username', Icons.alternate_email),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (!RegExp(r'^@?[A-Za-z0-9_.]{3,30}$').hasMatch(value)) {
                  return 'Username 3–30 karakter; gunakan huruf, angka, titik, atau garis bawah';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _bioController,
              maxLines: 3,
              maxLength: 150,
              decoration: _decoration(
                  'Bio Profil (Opsional)', Icons.description_outlined),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _whatsappController,
              keyboardType: TextInputType.phone,
              decoration: _decoration(
                  'Nomor WhatsApp (Opsional)', Icons.phone_outlined),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isNotEmpty &&
                    !RegExp(r'^[0-9]{10,15}$').hasMatch(value)) {
                  return 'Masukkan nomor WhatsApp yang valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _simpan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: profilBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Simpan Perubahan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class UserGuidePage extends StatelessWidget {
  const UserGuidePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Panduan Pengguna')),
    body: ListView(padding: const EdgeInsets.all(18), children: const [
      Text('Panduan MAVORA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      SizedBox(height: 14),
      ListTile(leading: Icon(Icons.search), title: Text('Cari produk'), subtitle: Text('Gunakan pencarian dan kategori untuk menemukan kebutuhan mahasiswa UMRAH.')),
      ListTile(leading: Icon(Icons.storefront), title: Text('Toko'), subtitle: Text('Lihat daftar toko dan cari nama toko melalui kolom pencarian.')),
      ListTile(leading: Icon(Icons.chat), title: Text('Chat'), subtitle: Text('Hubungi penjual melalui percakapan untuk bertanya tentang produk.')),
      ListTile(leading: Icon(Icons.add_box), title: Text('Jual produk'), subtitle: Text('Lengkapi nama, harga minimal Rp1.000, kategori, kondisi, lokasi COD, deskripsi, dan foto produk.')),
      ListTile(leading: Icon(Icons.person), title: Text('Profil'), subtitle: Text('Kelola data akun, toko, produk milikmu, dan daftar favorit.')),
      ListTile(leading: Icon(Icons.handshake), title: Text('Transaksi'), subtitle: Text('Transaksi dilakukan secara COD di lingkungan kampus.')),
    ]),
  );
}
