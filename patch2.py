from pathlib import Path
p=Path('lib/home_screen.dart'); s=p.read_text()
# product detail page receives seller products callback
s=s.replace("""          onToggleFavorite: () => toggleFavorite(product),
        ),""", """          onToggleFavorite: () => toggleFavorite(product),
          sellerProducts: products.where((p) => p['id_mahasiswa']?.toString() == product['id_mahasiswa']?.toString()).toList(),
          onOpenSellerProduct: bukaDetailProduk,
        ),""",1)
s=s.replace("""class ProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> product;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
""", """class ProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> product;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final List<Map<String, dynamic>> sellerProducts;
  final ValueChanged<Map<String, dynamic>> onOpenSellerProduct;
""")
s=s.replace("""    required this.onToggleFavorite,
  });""", """    required this.onToggleFavorite,
    this.sellerProducts = const [],
    required this.onOpenSellerProduct,
  });""",1)
s=s.replace("final sellerProducts = products.where((p) => p['id_mahasiswa']?.toString() == product['id_mahasiswa']?.toString()).toList();", "final sellerProducts = widget.sellerProducts;")
s=s.replace("bukaDetailProduk(item);", "widget.onOpenSellerProduct(item);")
# delete action on seller product details
s=s.replace("""  final VoidCallback onEdit;

  const SellerProductDetailPage(
      {super.key, required this.product, required this.onEdit});""", """  final VoidCallback onEdit;
  final Future<void> Function()? onDelete;

  const SellerProductDetailPage({super.key, required this.product, required this.onEdit, this.onDelete});""")
s=s.replace("""                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_note, size: 25),
                      label: const Text('Kelola Produk',""", """                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_note, size: 25),
                      label: const Text('Kelola Produk',""")
# append delete button adjacent to edit button row
old="""                    child: ElevatedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_note, size: 25),
                      label: const Text('Kelola Produk',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: homeBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17))),
                    )))),"""
new="""                    child: Row(children: [
                      Expanded(child: ElevatedButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_note, size: 23),
                        label: const Text('Kelola Produk', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(backgroundColor: homeBlue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
                      )),
                      if (onDelete != null) ...[
                        const SizedBox(width: 9),
                        IconButton.filledTonal(onPressed: onDelete, tooltip: 'Hapus produk', icon: const Icon(Icons.delete_outline, color: Colors.red)),
                      ],
                    ])))),"""
s=s.replace(old,new)
# add delete callback at caller
s=s.replace("""          onEdit: () async {
            final updated = await Navigator.push<bool>(""", """          onDelete: () async {
            final confirm = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
              title: const Text('Hapus produk?'), content: const Text('Produk ini akan dihapus dari toko dan katalog.'),
              actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')), TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus', style: TextStyle(color: Colors.red)))],
            ));
            if (confirm != true) return;
            try { await dataService.deleteProduct(product['id'].toString()); if (mounted) { setState(() { myProducts.removeWhere((p) => p['id'].toString() == product['id'].toString()); }); Navigator.pop(context); } }
            catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Produk gagal dihapus: $error'))); }
          },
          onEdit: () async {
            final updated = await Navigator.push<bool>(""",1)
p.write_text(s)

# data service delete method
p=Path('lib/services/mavora_data_service.dart'); s=p.read_text()
marker='  Future<int> incrementProductView(String productId) async {'
method='''  Future<void> deleteProduct(String productId) async {
    await _client.from('produk').delete()
        .eq('id_produk', productId)
        .eq('id_mahasiswa', userId);
  }

'''
s=s.replace(marker,method+marker)
p.write_text(s)

# profile remove remaining rating code and add menu help, clean rating-related code
p=Path('lib/profil_saya_screen.dart'); s=p.read_text()
# remove rating UI block
start=s.find("        const Text(\n          'Penilaian Pembeli',")
end=s.find("        Row(\n          mainAxisAlignment: MainAxisAlignment.spaceBetween,",start)
if start!=-1 and end!=-1: s=s[:start]+s[end:]
# remove total rating getters
start=s.find('  double get totalRating {')
end=s.find('  @override\n  Widget build(BuildContext context)',start)
if start!=-1 and end!=-1: s=s[:start]+s[end:]
# remove review item action function, since not used
start=s.find('  void bukaDialogUlasan() {')
end=s.find('  void bukaDialogLogout()',start)
if start!=-1 and end!=-1: s=s[:start]+s[end:]
p.write_text(s)
