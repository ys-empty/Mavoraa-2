import 'package:flutter/material.dart';

import '../../services/admin_mahasiswa_service.dart';

class AdminMahasiswaScreen extends StatefulWidget {
  const AdminMahasiswaScreen({super.key});

  @override
  State<AdminMahasiswaScreen> createState() => _AdminMahasiswaScreenState();
}

class _AdminMahasiswaScreenState extends State<AdminMahasiswaScreen> {
  static const Color _blue = Color(0xFF0875E8);
  final AdminMahasiswaService _service = AdminMahasiswaService();
  final TextEditingController _searchController = TextEditingController();

  String _statusFilter = 'semua';
  late Future<List<Map<String, dynamic>>> _studentsFuture;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _studentsFuture = _loadStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadStudents() {
    return _service.getMahasiswa(
      search: _searchController.text,
      status: _statusFilter,
    );
  }

  Future<void> _refresh() async {
    final future = _loadStudents();
    setState(() {
      _studentsFuture = future;
    });
    await future;
  }

  void _applyFilters() {
    setState(() {
      _studentsFuture = _loadStudents();
    });
  }

  Future<void> _changeStatus(Map<String, dynamic> student) async {
    final currentStatus = (student['status'] ?? '').toString();
    final nextStatus = currentStatus == 'aktif' ? 'ditangguhkan' : 'aktif';
    final name = (student['nama'] ?? 'Mahasiswa').toString();
    final isSuspend = nextStatus == 'ditangguhkan';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isSuspend ? 'Tangguhkan akun?' : 'Aktifkan akun?'),
        content: Text(
          isSuspend
              ? 'Akun $name akan ditangguhkan. Mahasiswa tersebut tidak dapat menggunakan akun seperti biasa.'
              : 'Akun $name akan diaktifkan kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isSuspend ? const Color(0xFFC24132) : _blue,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isSuspend ? 'Tangguhkan' : 'Aktifkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _updating = true);
    try {
      await _service.ubahStatusMahasiswa(
        idMahasiswa: student['id'].toString(),
        status: nextStatus,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status $name berhasil diubah.')),
      );
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status: $error'),
          backgroundColor: const Color(0xFFC24132),
        ),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  void _showStudentDetail(Map<String, dynamic> student) {
    final status = (student['status'] ?? '-').toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail Mahasiswa',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              _detailRow('Nama', student['nama']),
              _detailRow('NIM', student['nim']),
              _detailRow('Email', student['email']),
              _detailRow('Nomor WhatsApp', student['nomor_whatsapp']),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const SizedBox(width: 125, child: Text('Status')),
                    _StatusChip(status: status),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, dynamic value) {
    final text = value == null || value.toString().trim().isEmpty
        ? '-'
        : value.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
          ),
          Expanded(
            child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manajemen Mahasiswa',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _applyFilters(),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau NIM mahasiswa',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Cari',
                      onPressed: _applyFilters,
                      icon: const Icon(Icons.arrow_forward_rounded),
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
                    _filterChip('aktif', 'Aktif'),
                    _filterChip('ditangguhkan', 'Ditangguhkan'),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _studentsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return _errorState(snapshot.error.toString());
                    }
                    final students = snapshot.data ?? [];
                    if (students.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 110),
                            Icon(Icons.people_outline_rounded, size: 48, color: Colors.grey),
                            SizedBox(height: 12),
                            Center(child: Text('Mahasiswa tidak ditemukan.')),
                          ],
                        ),
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: students.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) => _studentCard(students[index]),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          if (_updating)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.08),
                child: const Center(child: CircularProgressIndicator()),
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
        onSelected: (_) {
          setState(() {
            _statusFilter = value;
            _studentsFuture = _loadStudents();
          });
        },
      ),
    );
  }

  Widget _studentCard(Map<String, dynamic> student) {
    final status = (student['status'] ?? '-').toString();
    final isActive = status == 'aktif';
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE8EDF3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _showStudentDetail(student),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFEAF3FF),
                    child: Text(
                      ((student['nama'] ?? 'M').toString().trim().isNotEmpty
                              ? (student['nama'] ?? 'M').toString().trim()[0]
                              : 'M')
                          .toUpperCase(),
                      style: const TextStyle(color: _blue, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (student['nama'] ?? 'Tanpa nama').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'NIM ${student['nim'] ?? '-'}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  _StatusChip(status: status),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                (student['email'] ?? '-').toString(),
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.open_in_new_rounded, size: 15, color: _blue),
                  const SizedBox(width: 5),
                  const Text('Lihat detail', style: TextStyle(color: _blue, fontSize: 12)),
                  const Spacer(),
                  TextButton(
                    onPressed: _updating ? null : () => _changeStatus(student),
                    style: TextButton.styleFrom(
                      foregroundColor: isActive ? const Color(0xFFC24132) : const Color(0xFF168653),
                    ),
                    child: Text(isActive ? 'Tangguhkan' : 'Aktifkan'),
                  ),
                ],
              ),
            ],
          ),
        ),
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
              'Data mahasiswa belum dapat dimuat',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _studentsFuture = _loadStudents();
                });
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
    final active = status == 'aktif';
    final color = active ? const Color(0xFF168653) : const Color(0xFFC24132);
    final label = active ? 'Aktif' : status == 'ditangguhkan' ? 'Ditangguhkan' : status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}
