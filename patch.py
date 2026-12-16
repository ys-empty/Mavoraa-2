from pathlib import Path
p=Path('lib/home_screen.dart'); s=p.read_text()
# Home nav: replace favorite page with store directory and profile gets favorites
s=s.replace('      buildFavoritePage(),\n', '      buildStorePage(),\n')
s=s.replace('        products: myProducts,\n        sellerProfile: sellerProfile,', "        products: myProducts,\n        favoriteProducts: products.where(isFavorite).toList(),\n        onOpenFavorite: bukaDetailProduk,\n        sellerProfile: sellerProfile,")
s=s.replace("            label: 'Favorit',", "            label: 'Toko',")
s=s.replace('icon: Icon(Icons.favorite_border),\n            activeIcon: Icon(Icons.favorite),', 'icon: Icon(Icons.storefront_outlined),\n            activeIcon: Icon(Icons.storefront),')
# remove old favorite page function, replace with store directory UI based on available catalog sellers
start=s.find('  Widget buildFavoritePage() {')
end=s.find('  Widget buildSimplePage(', start)
if start!=-1 and end!=-1:
    s=s[:start]+'''  Widget buildStorePage() {
    final bySeller = <String, List<Map<String, dynamic>>>{};
    for (final product in products.where((p) => p['status'] != 'Terjual')) {
      final seller = (product['seller'] ?? 'Mahasiswa UMRAH').toString();
      bySeller.putIfAbsent(seller, () => []).add(product);
    }
    final stores = bySeller.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    return StoreDirectoryView(
      stores: stores,
      onOpenProduct: bukaDetailProduk,
    );
  }

'''+s[end:]
# Add StoreDirectoryView widget before RegionProductsPage
marker='class RegionProductsPage extends StatefulWidget {'
store='''class StoreDirectoryView extends StatefulWidget {
  final List<MapEntry<String, List<Map<String, dynamic>>>> stores;
  final ValueChanged<Map<String, dynamic>> onOpenProduct;
  const StoreDirectoryView({super.key, required this.stores, required this.onOpenProduct});
  @override
  State<StoreDirectoryView> createState() => _StoreDirectoryViewState();
}

class _StoreDirectoryViewState extends State<StoreDirectoryView> {
  final controller = TextEditingController();
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final query = controller.text.trim().toLowerCase();
    final visible = widget.stores.where((e) => e.key.toLowerCase().contains(query)).toList();
    return Scaffold(
      backgroundColor: homeBackground,
      appBar: AppBar(title: const Text('Toko Mahasiswa', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: Colors.white),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: TextField(
          controller: controller,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: 'Cari nama toko atau penjual...', prefixIcon: const Icon(Icons.search, color: homeBlue), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)),
        )),
        Expanded(child: visible.isEmpty ? const Center(child: Text('Belum ada toko yang memiliki produk tersedia.')) : ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), itemCount: visible.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) { final store = visible[i]; final first = store.value.first; final photo = (first['sellerPhoto'] ?? '').toString();
            return Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: homeLightBlue, backgroundImage: photo.isNotEmpty ? mavoraImageProvider(photo) : null, child: photo.isEmpty ? const Icon(Icons.storefront, color: homeBlue) : null),
              title: Text(store.key, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${store.value.length} produk tersedia'),
              children: store.value.map((product) => ListTile(
                leading: SizedBox(width: 48, height: 48, child: product['images'] is List && (product['images'] as List).isNotEmpty ? Image(image: mavoraImageProvider((product['images'] as List).first.toString()), fit: BoxFit.cover) : const Icon(Icons.shopping_bag_outlined)),
                title: Text(product['name']?.toString() ?? 'Produk'),
                subtitle: Text(product['price']?.toString() ?? ''),
                onTap: () => widget.onOpenProduct(product),
              )).toList(),
            ));
          },
        )),
      ]),
    );
  }
}

'''
s=s.replace(marker,store+marker)
# Product detail remove report icon and handler/class block
s=s.replace("                            const SizedBox(width: 10),\n                            _circleButton(\n                              Icons.flag_outlined,\n                              _laporkanProduk,\n                            ),\n", "")
start=s.find('  Future<void> _laporkanProduk() async {')
end=s.find('\n  @override\n  Widget build(BuildContext context)', start)
if start!=-1 and end!=-1: s=s[:start]+s[end:]
start=s.find('class _FormLaporanProduk extends StatefulWidget')
end=s.find('class ', start+10)
if start!=-1 and end!=-1: s=s[:start]+s[end:]
# WhatsApp message greeting and details
s=s.replace("final pesan = 'Halo, saya tertarik dengan produk $namaProduk '\n        'yang dijual di MAVORA. Apakah produknya masih tersedia?';", "final hargaProduk = widget.product['price']?.toString() ?? '-';\n    final linkProduk = 'https://mavora.umrah.ac.id/produk/${widget.product['id'] ?? ''}';\n    final pesan = 'Halo kak, saya tertarik dengan produk $namaProduk.\\n'\n        'Harga: $hargaProduk\\n'\n        'Link produk: $linkProduk\\n'\n        'Apakah produknya masih tersedia?';")
# Seller profile area make tappable (opens product list sheet)
old="""              Row(children: [
                const CircleAvatar(
                    backgroundColor: homeLightBlue,
                    child: Icon(Icons.person, color: homeBlue)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                        product['seller']?.toString() ?? 'Penjual MAVORA',
                        style: const TextStyle(fontWeight: FontWeight.bold)))
              ]),"""
new="""              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  final sellerName = product['seller']?.toString() ?? 'Penjual MAVORA';
                  final sellerProducts = products.where((p) => p['id_mahasiswa']?.toString() == product['id_mahasiswa']?.toString()).toList();
                  showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (sheetContext) => SafeArea(child: Padding(padding: const EdgeInsets.all(18), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(sellerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text('${sellerProducts.length} produk penjual'), const SizedBox(height: 12), Flexible(child: ListView(shrinkWrap: true, children: sellerProducts.map((item) => ListTile(title: Text(item['name']?.toString() ?? 'Produk'), subtitle: Text(item['price']?.toString() ?? ''), onTap: () { Navigator.pop(sheetContext); bukaDetailProduk(item); })).toList()))]))));
                },
                child: Row(children: [
                  const CircleAvatar(backgroundColor: homeLightBlue, child: Icon(Icons.person, color: homeBlue)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(product['seller']?.toString() ?? 'Penjual MAVORA', style: const TextStyle(fontWeight: FontWeight.bold))),
                  const Icon(Icons.chevron_right, color: homeBlue),
                ]),
              ),"""
s=s.replace(old,new)
# remove brown color on seller product management
s=s.replace('backgroundColor: const Color(0xFF5D4037),','backgroundColor: homeBlue,')
p.write_text(s)

# listing form: minimum Rp1000 + forbidden words rejection
p=Path('lib/jual_produk_screen.dart'); s=p.read_text()
s=s.replace("  Future<void> postingProduk() async {\n  if (isSaving", "  Future<void> postingProduk() async {\n  if (isSaving")
needle="""  if (selectedCategory == null ||
      selectedCondition == null ||
      selectedLocation == null) {
    tampilkanPesan('Lengkapi kategori, kondisi, dan lokasi COD.');
    return;
  }
"""
insert=needle+"""
  final hargaAngka = int.tryParse(hargaController.text.replaceAll('.', '').trim()) ?? 0;
  if (hargaAngka < 1000) {
    tampilkanPesan('Harga minimal produk adalah Rp1.000.');
    return;
  }
  const kataTerlarang = <String>[
    'narkoba', 'sabu', 'ganja', 'kokain', 'heroin', 'ekstasi',
    'senjata api', 'pistol', 'amunisi', 'bom', 'bahan peledak',
    'obat keras', 'jual akun curian', 'barang curian',
  ];
  final kontenProduk = '${namaController.text} ${deskripsiController.text}'.toLowerCase();
  final kataTerlarangDitemukan = kataTerlarang.where((kata) => kontenProduk.contains(kata)).toList();
  if (kataTerlarangDitemukan.isNotEmpty) {
    tampilkanPesan('Produk tidak dapat diposting karena memuat kata atau barang yang dilarang.');
    return;
  }
"""
s=s.replace(needle,insert)
s=s.replace("hint: 'Contoh: Rp0',", "hint: '1.000',")
s=s.replace("int.parse(angka) <= 0", "int.parse(angka) < 1000")
s=s.replace("return 'Masukkan harga yang benar';", "return 'Harga minimal Rp1.000';")
s=s.replace("'Produk tersimpan dan menunggu persetujuan moderator.'", "'Produk berhasil disimpan.'")
p.write_text(s)

# Profile: remove rating UI, add favorites list, user guide in menu
p=Path('lib/profil_saya_screen.dart'); s=p.read_text()
s=s.replace("  final List<Map<String, dynamic>> products;", "  final List<Map<String, dynamic>> products;\n  final List<Map<String, dynamic>> favoriteProducts;\n  final Function(Map<String, dynamic>)? onOpenFavorite;")
s=s.replace("    this.products = const [],", "    this.products = const [],\n    this.favoriteProducts = const [],\n    this.onOpenFavorite,")
s=s.replace("          if (sudahPunyaToko) _buildSellerView() else _buildBuyerView(),", "          if (sudahPunyaToko) _buildSellerView() else _buildBuyerView(),\n          const SizedBox(height: 20),\n          _buildFavorites(),")
# remove buyer/seller social follower strip, and rating widgets from seller view
s=s.replace("""        const SizedBox(height: 22),
        const Text(
          'Penilaian Pembeli',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        const SizedBox(height: 12),
        _buildRatingCard(),
""", "")
s=s.replace("""              _activityStat(
                Icons.star_outline,
                'Ulasan',
                totalRating.toStringAsFixed(1),
              ),""", "")
s=s.replace("""              _socialStat('Produk', jumlahProduk),
              _verticalDivider(),
              _socialStat('Pengikut', loadingSocial ? null : pengikut),
              _verticalDivider(),
              _socialStat('Mengikuti', loadingSocial ? null : mengikuti),""", """              _socialStat('Produk', jumlahProduk),
              _verticalDivider(),
              _socialStat('Pengikut', loadingSocial ? null : pengikut),
              _verticalDivider(),
              _socialStat('Mengikuti', loadingSocial ? null : mengikuti),""")
# remove menu rate item block
old="""              const SizedBox(height: 10),
              _menuItem(
                Icons.star_outline,
                'Beri Ulasan Aplikasi',
                'Bagikan pengalaman menggunakan MAVORA',
                () {
                  Navigator.pop(sheetContext);
                  bukaDialogUlasan();
                },
              ),
"""
s=s.replace(old,"""              const SizedBox(height: 10),
              _menuItem(Icons.menu_book_outlined, 'Panduan Pengguna', 'Pelajari cara menggunakan MAVORA', () {
                Navigator.pop(sheetContext);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const UserGuidePage()));
              }),
""")
# remove rating methods and widget to avoid unused DB access? remove from init call and fields + methods block via markers
s=s.replace('    _loadSellerRating();\n','')
s=s.replace("  final Map<int, int> ratingCounts = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};\n  bool loadingRating = true;\n",'')
start=s.find('  Future<void> _loadSellerRating() async {')
end=s.find('\n  @override\n  void didUpdateWidget',start)
if start!=-1 and end!=-1: s=s[:start]+s[end:]
start=s.find('  Widget _buildRatingCard() {')
end=s.find('  Widget _buildProducts()',start)
if start!=-1 and end!=-1: s=s[:start]+s[end:]
# remove totalRating getter if present
s=s.replace("  double get totalRating {\n    final jumlah = ratingCounts.values.fold<int>(0, (a, b) => a + b);\n    if (jumlah == 0) return 0;\n    var total = 0;\n    ratingCounts.forEach((star, count) => total += star * count);\n    return total / jumlah;\n  }\n\n  int get totalUlasan {\n    return ratingCounts.values.fold(0, (a, b) => a + b);\n  }\n",'')
# Insert favorites and user guide widgets before _buildProducts
marker='  Widget _buildProducts() {'
add='''  Widget _buildFavorites() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Favorit Saya', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 10),
      if (widget.favoriteProducts.isEmpty)
        Container(width: double.infinity, padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)), child: const Text('Produk favorit yang kamu simpan akan muncul di sini.', style: TextStyle(color: Colors.grey)))
      else
        ...widget.favoriteProducts.map((product) => Card(color: Colors.white, elevation: 0, child: ListTile(
          leading: const Icon(Icons.favorite, color: Colors.pink),
          title: Text(product['name']?.toString() ?? 'Produk'),
          subtitle: Text(product['price']?.toString() ?? ''),
          onTap: widget.onOpenFavorite == null ? null : () => widget.onOpenFavorite!(product),
        ))),
    ]);
  }

'''
s=s.replace(marker,add+marker)
# add simple user guide class at file end
s += '''\n\nclass UserGuidePage extends StatelessWidget {\n  const UserGuidePage({super.key});\n  @override\n  Widget build(BuildContext context) => Scaffold(\n    appBar: AppBar(title: const Text('Panduan Pengguna')),\n    body: ListView(padding: const EdgeInsets.all(18), children: const [\n      Text('Panduan MAVORA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),\n      SizedBox(height: 14),\n      ListTile(leading: Icon(Icons.search), title: Text('Cari produk'), subtitle: Text('Gunakan pencarian dan kategori untuk menemukan kebutuhan mahasiswa UMRAH.')),\n      ListTile(leading: Icon(Icons.storefront), title: Text('Toko'), subtitle: Text('Lihat daftar toko dan cari nama toko melalui kolom pencarian.')),\n      ListTile(leading: Icon(Icons.chat), title: Text('Chat'), subtitle: Text('Hubungi penjual melalui percakapan untuk bertanya tentang produk.')),\n      ListTile(leading: Icon(Icons.add_box), title: Text('Jual produk'), subtitle: Text('Lengkapi nama, harga minimal Rp1.000, kategori, kondisi, lokasi COD, deskripsi, dan foto produk.')),\n      ListTile(leading: Icon(Icons.person), title: Text('Profil'), subtitle: Text('Kelola data akun, toko, produk milikmu, dan daftar favorit.')),\n      ListTile(leading: Icon(Icons.handshake), title: Text('Transaksi'), subtitle: Text('Transaksi dilakukan secara COD di lingkungan kampus.')),\n    ]),\n  );\n}\n'''
p.write_text(s)
