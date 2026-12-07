// ignore_for_file: unnecessary_underscores, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/produk_service/produk_service.dart';
import '../../theme/app_colors.dart';
import 'tambah_produk.dart';

class ProdukPage extends StatefulWidget {
  const ProdukPage({super.key});

  @override
  State<ProdukPage> createState() => _ProdukPageState();
}

class _ProdukPageState extends State<ProdukPage> {
  final ProdukService service = ProdukService();

  String searchQuery = "";
  String selectedFilter = "Semua";

  String getStatus(int stok) {
    if (stok == 0) return "Habis";
    if (stok <= 5) return "Menipis";
    return "Aman";
  }

  Color getColor(int stok) {
    if (stok == 0) return AppColors.danger;
    if (stok <= 5) return AppColors.warning;
    return AppColors.success;
  }

  double getProgress(int stok) {
    if (stok <= 0) return 0;
    if (stok >= 50) return 1;
    return stok / 50;
  }

  String formatRupiah(num value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ".",
    );
  }

  int parseRupiah(String value) {
    return int.tryParse(value.replaceAll('.', '').trim()) ?? 0;
  }

  void _showDeleteDialog(String id, String nama) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon warning
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 14),

                const Text(
                  "Hapus Produk?",
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  "Apakah kamu yakin ingin menghapus produk \"$nama\"? Tindakan ini tidak dapat dibatalkan.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textGrey,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "Batal",
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await service.hapusProduk(id);
                          if (!mounted) return;
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "Hapus",
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void showEditDialog(String id, Map<String, dynamic> data) {
    final nama = TextEditingController(text: data['nama'] ?? "");
    final harga = TextEditingController(text: formatRupiah(data['harga'] ?? 0));
    final stok = TextEditingController(text: (data['stok'] ?? 0).toString());

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          color: AppColors.primaryBlue,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Edit Produk",
                              style: TextStyle(
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              "Perbarui informasi produk",
                              style: TextStyle(
                                color: AppColors.textGrey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  _editField(
                    controller: nama,
                    label: "Nama Produk",
                    icon: Icons.fastfood_rounded,
                  ),
                  const SizedBox(height: 10),

                  _editField(
                    controller: harga,
                    label: "Harga Produk",
                    icon: Icons.payments_rounded,
                    keyboardType: TextInputType.number,
                    inputFormatters: [RupiahInputFormatter()],
                  ),
                  const SizedBox(height: 10),

                  _editField(
                    controller: stok,
                    label: "Stok Produk",
                    icon: Icons.inventory_2_rounded,
                    keyboardType: TextInputType.number,
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textGrey,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            "Batal",
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (nama.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Nama produk tidak boleh kosong",
                                  ),
                                ),
                              );
                              return;
                            }

                            await FirebaseFirestore.instance
                                .collection('produk')
                                .doc(id)
                                .update({
                                  "nama": nama.text.trim(),
                                  "harga": parseRupiah(harga.text),
                                  "stok": int.tryParse(stok.text.trim()) ?? 0,
                                });

                            if (!mounted) return;
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            "Simpan",
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _editField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: const TextStyle(
        color: AppColors.textDark,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19, color: AppColors.textGrey),
        filled: true,
        fillColor: AppColors.inputFill,
        labelStyle: const TextStyle(color: AppColors.textGrey, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  List<QueryDocumentSnapshot> applyFilter(List<QueryDocumentSnapshot> docs) {
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      final nama = (data['nama'] ?? '').toString().toLowerCase();
      final kategori = data['kategori'] ?? "Umum";
      final stok = data['stok'] ?? 0;

      final matchSearch = nama.contains(searchQuery);

      if (selectedFilter == "Semua") return matchSearch;

      if (selectedFilter == "Stok Kritis") {
        return matchSearch && stok <= 5;
      }

      return matchSearch && kategori == selectedFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          "Produk",
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: service.getProduk(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            );
          }

          final docs = snapshot.data!.docs;
          final filtered = applyFilter(docs);

          final total = docs.length;
          final kritis = docs.where((e) {
            final data = e.data() as Map<String, dynamic>;
            return (data['stok'] ?? 0) <= 5;
          }).length;

          final aman = docs.where((e) {
            final data = e.data() as Map<String, dynamic>;
            return (data['stok'] ?? 0) > 5;
          }).length;

          return LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth > 620
                  ? 620.0
                  : constraints.maxWidth;

              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: maxWidth,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _header(),
                        const SizedBox(height: 14),
                        _searchAddBar(),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: summaryCard(
                                title: "Total",
                                value: total.toString(),
                                icon: Icons.inventory_2_rounded,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: summaryCard(
                                title: "Kritis",
                                value: kritis.toString(),
                                icon: Icons.warning_amber_rounded,
                                color: AppColors.danger,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: summaryCard(
                                title: "Aman",
                                value: aman.toString(),
                                icon: Icons.check_circle_outline_rounded,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),
                        _filterChips(),
                        const SizedBox(height: 14),

                        filtered.isEmpty
                            ? _emptyState()
                            : ListView.builder(
                                itemCount: filtered.length,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemBuilder: (context, i) {
                                  final doc = filtered[i];
                                  final data =
                                      doc.data() as Map<String, dynamic>;

                                  final nama = data['nama'] ?? '-';
                                  final harga = data['harga'] ?? 0;
                                  final stok = data['stok'] ?? 0;
                                  final image = data['imageUrl'] ?? "";
                                  final kategori = data['kategori'] ?? "Umum";

                                  return productCard(
                                    id: doc.id,
                                    data: data,
                                    nama: nama,
                                    harga: harga,
                                    stok: stok,
                                    image: image,
                                    kategori: kategori,
                                  );
                                },
                              ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.20),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Row(
        children: [
          Icon(Icons.storefront_rounded, color: Colors.white, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Produk Saya",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  "Kelola menu, harga, dan stok angkringan",
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchAddBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.035),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              onChanged: (val) {
                setState(() {
                  searchQuery = val.toLowerCase();
                });
              },
              style: const TextStyle(fontSize: 14),
              decoration: const InputDecoration(
                hintText: "Cari produk...",
                hintStyle: TextStyle(color: AppColors.textLight),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.textGrey,
                  size: 21,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Container(
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            color: AppColors.primaryBlue,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlue.withOpacity(0.22),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 25),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TambahProdukPage()),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          filterChip("Semua"),
          filterChip("Umum"),
          filterChip("Makanan"),
          filterChip("Minuman"),
          filterChip("Sate"),
          filterChip("Lainnya"),
          filterChip("Stok Kritis"),
        ],
      ),
    );
  }

  Widget filterChip(String text) {
    final isActive = selectedFilter == text;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = text;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 7),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryBlue : AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppColors.primaryBlue : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isActive ? 0.06 : 0.025),
              blurRadius: 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isActive ? Colors.white : AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  Widget productCard({
    required String id,
    required Map<String, dynamic> data,
    required String nama,
    required num harga,
    required int stok,
    required String image,
    required String kategori,
  }) {
    final status = getStatus(stok);
    final color = getColor(stok);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 9,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final isVerySmall = c.maxWidth < 330;

          if (isVerySmall) {
            return Column(
              children: [
                Row(
                  children: [
                    _productImage(image),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _productInfo(
                        nama: nama,
                        harga: harga,
                        stok: stok,
                        kategori: kategori,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    _statusBadge(status, color),
                    const Spacer(),
                    _miniActionButton(
                      icon: Icons.edit_rounded,
                      color: AppColors.primaryBlue,
                      onTap: () => showEditDialog(id, data),
                    ),
                    const SizedBox(width: 6),
                    // SESUDAH
                    _miniActionButton(
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.danger,
                      onTap: () => _showDeleteDialog(id, nama),
                    ),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              _productImage(image),
              const SizedBox(width: 10),
              Expanded(
                child: _productInfo(
                  nama: nama,
                  harga: harga,
                  stok: stok,
                  kategori: kategori,
                  color: color,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  _statusBadge(status, color),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _miniActionButton(
                        icon: Icons.edit_rounded,
                        color: AppColors.primaryBlue,
                        onTap: () => showEditDialog(id, data),
                      ),
                      const SizedBox(width: 5),
                      // SESUDAH
                      _miniActionButton(
                        icon: Icons.delete_outline_rounded,
                        color: AppColors.danger,
                        onTap: () => _showDeleteDialog(id, nama),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _productImage(String image) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: image != ""
          ? Image.network(
              image,
              width: 66,
              height: 66,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _imagePlaceholder(),
            )
          : _imagePlaceholder(),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 66,
      height: 66,
      color: AppColors.inputFill,
      child: const Icon(
        Icons.image_rounded,
        color: AppColors.textLight,
        size: 28,
      ),
    );
  }

  Widget _productInfo({
    required String nama,
    required num harga,
    required int stok,
    required String kategori,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nama,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          kategori,
          style: const TextStyle(color: AppColors.textGrey, fontSize: 10.5),
        ),
        const SizedBox(height: 4),
        Text(
          "Rp ${formatRupiah(harga)}",
          style: const TextStyle(
            color: AppColors.primaryBlue,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                  value: getProgress(stok),
                  minHeight: 6,
                  backgroundColor: AppColors.inputFill,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              "$stok stok",
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textGrey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 10.5,
        ),
      ),
    );
  }

  Widget _miniActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 17),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 42,
            color: AppColors.textLight,
          ),
          SizedBox(height: 10),
          Text(
            "Produk tidak ditemukan",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            "Coba ubah kata kunci pencarian atau filter produk.",
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textGrey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class RupiahInputFormatter extends TextInputFormatter {
  String _format(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) return '';

    return digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ".",
    );
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = _format(newValue.text);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
