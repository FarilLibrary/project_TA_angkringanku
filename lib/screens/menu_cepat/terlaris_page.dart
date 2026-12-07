// ignore_for_file: deprecated_member_use, avoid_types_as_parameter_names

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import '../../theme/app_colors.dart';

class TerlarisPage extends StatefulWidget {
  const TerlarisPage({super.key});

  @override
  State<TerlarisPage> createState() => _TerlarisPageState();
}

class _TerlarisPageState extends State<TerlarisPage> {
  DateTime selectedMonth = DateTime.now();

  final formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final List<String> monthNames = const [
    "Jan",
    "Feb",
    "Mar",
    "Apr",
    "Mei",
    "Jun",
    "Jul",
    "Agu",
    "Sep",
    "Okt",
    "Nov",
    "Des",
  ];

  DateTime getStartOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  DateTime getEndOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 1);
  }

  double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  Future<List<Map<String, dynamic>>> getProdukTerlaris() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final start = getStartOfMonth(selectedMonth);
    final end = getEndOfMonth(selectedMonth);

    final snapshot = await FirebaseFirestore.instance
        .collection('transactions')
        .where('uid', isEqualTo: user.uid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .get();

    final Map<String, Map<String, dynamic>> produkMap = {};

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final type = (data['type'] ?? '').toString();
      if (type != 'income') continue;

      final rawItems = data['items'];

      if (rawItems == null || rawItems is! List) continue;

      for (final item in rawItems) {
        if (item is! Map) continue;

        final nama = (item['nama'] ?? 'Produk Tanpa Nama').toString();
        final produkId = (item['produkId'] ?? nama).toString();
        final qty = toDouble(item['qty']);
        final harga = toDouble(item['harga']);
        final subtotal = toDouble(item['subtotal']);

        if (qty <= 0) continue;

        if (!produkMap.containsKey(produkId)) {
          produkMap[produkId] = {
            'produkId': produkId,
            'nama': nama,
            'qty': 0.0,
            'harga': harga,
            'subtotal': 0.0,
          };
        }

        produkMap[produkId]!['qty'] =
            toDouble(produkMap[produkId]!['qty']) + qty;

        produkMap[produkId]!['subtotal'] =
            toDouble(produkMap[produkId]!['subtotal']) + subtotal;

        if (harga > 0) {
          produkMap[produkId]!['harga'] = harga;
        }
      }
    }

    final result = produkMap.values.toList();

    result.sort((a, b) {
      final qtyA = toDouble(a['qty']);
      final qtyB = toDouble(b['qty']);
      return qtyB.compareTo(qtyA);
    });

    return result;
  }

  void changeMonth(int month) {
    setState(() {
      selectedMonth = DateTime(selectedMonth.year, month);
    });
  }

  String get selectedMonthLabel {
    return "${monthNames[selectedMonth.month - 1]} ${selectedMonth.year}";
  }

  Color rankColor(int index) {
    if (index == 0) return AppColors.warning;
    if (index == 1) return AppColors.primaryBlue;
    if (index == 2) return Colors.brown;
    return AppColors.textGrey;
  }

  IconData rankIcon(int index) {
    if (index == 0) return Icons.emoji_events_rounded;
    if (index == 1) return Icons.workspace_premium_rounded;
    if (index == 2) return Icons.military_tech_rounded;
    return Icons.star_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          "Produk Terlaris",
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
      body: RefreshIndicator(
        color: AppColors.primaryBlue,
        onRefresh: () async {
          setState(() {});
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 620
                ? 620.0
                : constraints.maxWidth;

            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: maxWidth,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      headerCard(),
                      const SizedBox(height: 14),
                      monthChips(),
                      const SizedBox(height: 14),

                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: getProdukTerlaris(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return loadingState();
                          }

                          if (snapshot.hasError) {
                            return errorCard(snapshot.error.toString());
                          }

                          final data = snapshot.data ?? [];

                          if (data.isEmpty) {
                            return emptyCard();
                          }

                          final totalQty = data.fold<double>(
                            0,
                            (sum, item) => sum + toDouble(item['qty']),
                          );

                          final totalPenjualan = data.fold<double>(
                            0,
                            (sum, item) => sum + toDouble(item['subtotal']),
                          );

                          final topProduct = (data.first['nama'] ?? '-')
                              .toString();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              statisticCards(
                                totalProduk: data.length,
                                totalQty: totalQty,
                                totalPenjualan: totalPenjualan,
                              ),
                              const SizedBox(height: 14),
                              topProductCard(
                                name: topProduct,
                                qty: toDouble(data.first['qty']),
                                subtotal: toDouble(data.first['subtotal']),
                              ),
                              const SizedBox(height: 16),
                              sectionTitle(),
                              const SizedBox(height: 10),
                              ...List.generate(data.length, (index) {
                                final item = data[index];
                                return produkCard(
                                  item: item,
                                  index: index,
                                  maxQty: toDouble(data.first['qty']),
                                );
                              }),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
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
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Produk Terlaris",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "Berdasarkan transaksi kasir bulan $selectedMonthLabel",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget monthChips() {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 12,
        itemBuilder: (context, index) {
          final month = index + 1;
          final isSelected = selectedMonth.month == month;

          return GestureDetector(
            onTap: () => changeMonth(month),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 7),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryBlue : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.primaryBlue : AppColors.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isSelected ? 0.06 : 0.025),
                    blurRadius: 7,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  monthNames[index],
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget statisticCards({
    required int totalProduk,
    required double totalQty,
    required double totalPenjualan,
  }) {
    return Row(
      children: [
        Expanded(
          child: statCard(
            title: "Produk",
            value: "$totalProduk",
            icon: Icons.inventory_2_rounded,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: statCard(
            title: "Terjual",
            value: totalQty.toStringAsFixed(0),
            icon: Icons.shopping_cart_rounded,
            color: AppColors.warning,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: statCard(
            title: "Penjualan",
            value: formatShortRupiah(totalPenjualan),
            icon: Icons.payments_rounded,
            color: AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget statCard({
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color,
              fontSize: 14,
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

  String formatShortRupiah(double value) {
    if (value >= 1000000) {
      final juta = value / 1000000;
      return "Rp ${juta.toStringAsFixed(juta >= 10 ? 0 : 1)} jt";
    }

    if (value >= 1000) {
      final ribu = value / 1000;
      return "Rp ${ribu.toStringAsFixed(ribu >= 10 ? 0 : 1)} rb";
    }

    return formatRupiah.format(value);
  }

  Widget topProductCard({
    required String name,
    required double qty,
    required double subtotal,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.13),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.warning,
              size: 27,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Produk Paling Laris",
                  style: TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "${qty.toStringAsFixed(0)} item • ${formatRupiah.format(subtotal)}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            "Ranking Produk",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
        ),
        Text(
          selectedMonthLabel,
          style: const TextStyle(
            color: AppColors.textGrey,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget produkCard({
    required Map<String, dynamic> item,
    required int index,
    required double maxQty,
  }) {
    final nama = (item['nama'] ?? 'Produk Tanpa Nama').toString();
    final qty = toDouble(item['qty']);
    final harga = toDouble(item['harga']);
    final subtotal = toDouble(item['subtotal']);

    final percent = maxQty == 0 ? 0.0 : (qty / maxQty).clamp(0.0, 1.0);
    final color = rankColor(index);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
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
        builder: (context, constraints) {
          final isSmall = constraints.maxWidth < 360;

          if (isSmall) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    rankBadge(index, color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: productInfo(
                        nama: nama,
                        qty: qty,
                        harga: harga,
                        color: color,
                        percent: percent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: subtotalBadge(subtotal),
                ),
              ],
            );
          }

          return Row(
            children: [
              rankBadge(index, color),
              const SizedBox(width: 10),
              Expanded(
                child: productInfo(
                  nama: nama,
                  qty: qty,
                  harga: harga,
                  color: color,
                  percent: percent,
                ),
              ),
              const SizedBox(width: 10),
              subtotalBadge(subtotal),
            ],
          );
        },
      ),
    );
  }

  Widget rankBadge(int index, Color color) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(rankIcon(index), color: color.withOpacity(0.22), size: 31),
          Text(
            "#${index + 1}",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget productInfo({
    required String nama,
    required double qty,
    required double harga,
    required Color color,
    required double percent,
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
            fontWeight: FontWeight.w900,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "${qty.toStringAsFixed(0)} item terjual • ${formatRupiah.format(harga)}",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textGrey,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 6,
            backgroundColor: AppColors.inputFill,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget subtotalBadge(double subtotal) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        formatRupiah.format(subtotal),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.primaryBlue,
          fontWeight: FontWeight.w900,
          fontSize: 11.5,
        ),
      ),
    );
  }

  Widget loadingState() {
    return const Padding(
      padding: EdgeInsets.only(top: 80),
      child: Center(
        child: CircularProgressIndicator(color: AppColors.primaryBlue),
      ),
    );
  }

  Widget emptyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      margin: const EdgeInsets.only(top: 28),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: AppColors.lightBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 31,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 13),
          const Text(
            "Belum ada produk terjual",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Produk terlaris akan muncul setelah ada transaksi dari kasir pada bulan $selectedMonthLabel.",
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget errorCard(String error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(top: 24),
      decoration: BoxDecoration(
        color: AppColors.danger.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.danger.withOpacity(0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Terjadi kesalahan saat memuat produk terlaris.\n$error",
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
