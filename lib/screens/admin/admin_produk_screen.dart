import 'package:flutter/material.dart';

import '../../services/admin_produk_service.dart';

class AdminProdukScreen extends StatefulWidget {
  const AdminProdukScreen({super.key});

  @override
  State<AdminProdukScreen> createState() => _AdminProdukScreenState();
}

class _AdminProdukScreenState extends State<AdminProdukScreen> {
  static const Color _blue = Color(0xFF0875E8);
  final AdminProdukService _service = AdminProdukService();
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Map<String, dynamic>>> _produkFuture;
  String _statusFilter = 'semua';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _produkFuture = _service.getProduk();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final future = _service.getProduk();
    setState(() {
      _produkFuture = future;
    });
    await future;
  }

  List<Map<String, dynamic>> _filterProduk(
    List<Map<String, dynamic>> products,
  ) {
    final query = _query.trim().toLowerCase();
    return products.where((product) {
      final status = (product['status_produk'] ?? '').toString();
      final matchesStatus = _statusFilter == 'semua' || status == _statusFilter;
      final searchable = [
        product['nama_produk'],
        product['nama_penjual'],
        product['username_penjual'],
        product['nama_toko'],
        product['nama_kategori'],
      ].whereType<Object>().join(' ').toLowerCase();
      return matchesStatus && (query.isEmpty || searchable.contains(query));
    }).toList();
  }

  String _rupiah(dynamic value) {
    final amount = (value as num?)?.round() ?? 0;
    final digits = amount.toString();
    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp$formatted';
  }

  String _dateLabel(dynamic value) {
    if (value == null) return '-';
    final date = DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return '-';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Monitoring Produk',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Cari produk, penjual, atau toko',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Hapus pencarian',
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
                filled: true,
                fillColor: const Color(0xFFF5F8FC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                _filterChip('semua', 'Semua'),
                _filterChip('tersedia', 'Tersedia'),
                _filterChip('terjual', 'Terjual'),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _produkFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _errorState(snapshot.error.toString());
                }
                final allProducts = snapshot.data ?? [];
                final products = _filterProduk(allProducts);
                if (products.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 110),
                        Icon(Icons.inventory_2_outlined,
                            size: 48, color: Colors.grey),
                        SizedBox(height: 12),
                        Center(child: Text('Produk tidak ditemukan.')),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _productCard(products[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = _statusFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: const Color(0xFFDCEEFF),
        labelStyle: TextStyle(
          color: selected ? _blue : Colors.black87,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _statusFilter = value),
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> product) {
    final status = (product['status_produk'] ?? '-').toString();
    final imageUrl = _service.getFotoUrl(product['foto_utama']?.toString());
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE8EDF3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _showProductDetail(product),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: imageUrl.isEmpty
                      ? _imagePlaceholder()
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _imagePlaceholder(),
                          loadingBuilder: (context, child, progress) =>
                              progress == null
                                  ? child
                                  : _imagePlaceholder(),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            (product['nama_produk'] ?? 'Tanpa nama').toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _StatusChip(status: status),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _rupiah(product['harga']),
                      style: const TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Penjual: ${(product['nama_penjual'] ?? '-').toString()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 11),
                    ),
                    Text(
                      '${product['kondisi'] ?? '-'} • ${product['nama_kategori'] ?? 'Lainnya'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Lihat detail produk',
                      style: TextStyle(
                        color: _blue,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFEAF3FF),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: _blue, size: 30),
    );
  }

  void _showProductDetail(Map<String, dynamic> product) {
    final imageUrl = _service.getFotoUrl(product['foto_utama']?.toString());
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.95,
        minChildSize: 0.55,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: imageUrl.isEmpty
                    ? _imagePlaceholder()
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _imagePlaceholder(),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              (product['nama_produk'] ?? 'Tanpa nama').toString(),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(
              _rupiah(product['harga']),
              style: const TextStyle(
                color: _blue,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _detailRow('Status', (product['status_produk'] ?? '-').toString()),
            _detailRow('Kategori', (product['nama_kategori'] ?? '-').toString()),
            _detailRow('Kondisi', (product['kondisi'] ?? '-').toString()),
            
            _detailRow('Jumlah dilihat', (product['jumlah_dilihat'] ?? 0).toString()),
            _detailRow('Penjual', (product['nama_penjual'] ?? '-').toString()),
            _detailRow('Username', (product['username_penjual'] ?? '-').toString()),
            _detailRow('Toko', (product['nama_toko'] ?? '-').toString()),
            _detailRow('WhatsApp toko', (product['whatsapp_penjual'] ?? '-').toString()),
            _detailRow('Lokasi COD', (product['lokasi_cod'] ?? '-').toString()),
            _detailRow('Alamat toko', (product['alamat_toko'] ?? '-').toString()),
            _detailRow('Dibuat pada', _dateLabel(product['dibuat_pada'])),
            const SizedBox(height: 8),
            const Text('Deskripsi', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text((product['deskripsi'] ?? '-').toString()),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8FC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.visibility_outlined, size: 18, color: _blue),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Halaman ini hanya untuk pemantauan. Perubahan produk tetap dilakukan oleh pemiliknya melalui aplikasi MAVORA.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ),
          const Text(': '),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  Widget _errorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Color(0xFFC24132)),
            const SizedBox(height: 12),
            const Text(
              'Data produk belum dapat dimuat',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                final future = _service.getProduk();
                setState(() => _produkFuture = future);
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final available = status == 'tersedia';
    final color = available ? const Color(0xFF168653) : const Color(0xFF7455C8);
    final label = available ? 'Tersedia' : status == 'terjual' ? 'Terjual' : status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700),
      ),
    );
  }
}
