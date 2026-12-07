// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/app_colors.dart';
import '../menu_cepat/produk_page.dart';
import '../../services/dashboard_service/dashboard_service.dart';
import '../menu_cepat/catat_manualpage.dart';
import '../menu_cepat/terlaris_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DashboardService _service = DashboardService();

  List<double> chartData = [];
  String namaUsaha = "";

  final formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    loadUserData();
    loadChartData();
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  Future<void> loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (doc.exists && mounted) {
      setState(() {
        namaUsaha = doc.data()?['namaUsaha'] ?? "User";
      });
    }
  }

  Future<void> loadChartData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;
    DateTime now = DateTime.now();
    List<double> data = [];

    for (int i = 6; i >= 0; i--) {
      DateTime day = now.subtract(Duration(days: i));

      final start = DateTime(day.year, day.month, day.day);
      final end = start.add(const Duration(days: 1));

      final snapshot = await FirebaseFirestore.instance
          .collection('transactions')
          .where('uid', isEqualTo: uid)
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('createdAt', isLessThan: Timestamp.fromDate(end))
          .get();

      double total = 0;

      for (var doc in snapshot.docs) {
        final d = doc.data();

        if (d['type'] == 'income') {
          total += _toDouble(d['total']);
        }
      }

      data.add(total);
    }

    if (!mounted) return;

    setState(() {
      chartData = data;
    });
  }

  String getGreeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) return "Selamat Pagi";
    if (hour < 15) return "Selamat Siang";
    if (hour < 18) return "Selamat Sore";
    return "Selamat Malam";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryBlue,
          onRefresh: () async {
            await loadUserData();
            await loadChartData();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 118),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),

                const SizedBox(height: 22),

                _sectionTitle(
                  title: "Ringkasan Hari Ini",
                  subtitle: "Pantau kondisi keuangan usaha hari ini",
                ),

                const SizedBox(height: 12),

                StreamBuilder<Map<String, double>>(
                  stream: _service.getTodaySummary(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return _loadingCard();
                    }

                    final data = snapshot.data!;

                    final income = data['income'] ?? 0;
                    final expense = data['expense'] ?? 0;
                    final profit = data['profit'] ?? 0;

                    return Column(
                      children: [
                        _mainSummaryCard(
                          title: "Pemasukan Hari Ini",
                          value: income,
                          icon: Icons.arrow_downward_rounded,
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: _smallSummaryCard(
                                title: "Pengeluaran",
                                value: expense,
                                icon: Icons.arrow_upward_rounded,
                                color: AppColors.danger,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _smallSummaryCard(
                                title: "Laba",
                                value: profit,
                                icon: Icons.trending_up_rounded,
                                color: profit >= 0
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                _sectionTitle(
                  title: "Ringkasan Bulan Ini",
                  subtitle: "Akumulasi transaksi bulan berjalan",
                ),

                const SizedBox(height: 12),

                StreamBuilder<Map<String, double>>(
                  stream: _service.getMonthlySummary(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return _loadingCard(height: 110);

                    final data = snapshot.data!;

                    return Row(
                      children: [
                        Expanded(
                          child: _monthlyCard(
                            title: "Pemasukan",
                            value: data['income'] ?? 0,
                            icon: Icons.wallet_rounded,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _monthlyCard(
                            title: "Pengeluaran",
                            value: data['expense'] ?? 0,
                            icon: Icons.payments_rounded,
                            color: AppColors.danger,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _monthlyCard(
                            title: "Laba",
                            value: data['profit'] ?? 0,
                            icon: Icons.show_chart_rounded,
                            color: (data['profit'] ?? 0) >= 0
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                _sectionTitle(
                  title: "Menu Cepat",
                  subtitle: "Akses fitur utama lebih cepat",
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _menuItem(
                        title: "Catat Manual",
                        icon: Icons.edit_note_rounded,
                        color: AppColors.primaryBlue,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CatatManualPage(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _menuItem(
                        title: "Produk",
                        icon: Icons.inventory_2_rounded,
                        color: AppColors.warning,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ProdukPage()),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _menuItem(
                        title: "Terlaris",
                        icon: Icons.workspace_premium_rounded,
                        color: const Color(0xFF8B5CF6),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => TerlarisPage()),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                _buildSalesChart(),

                const SizedBox(height: 24),

                _sectionTitle(
                  title: "Transaksi Terakhir",
                  subtitle: "Aktivitas terbaru yang tercatat",
                ),

                const SizedBox(height: 12),

                StreamBuilder<QuerySnapshot>(
                  stream: _service.getRecentTransactions(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return _loadingCard(height: 120);
                    }

                    final docs = snapshot.data!.docs.take(4).toList();

                    if (docs.isEmpty) {
                      return _emptyCard(
                        icon: Icons.receipt_long_outlined,
                        title: "Belum ada transaksi",
                        subtitle:
                            "Transaksi terbaru akan muncul setelah kamu mulai mencatat pemasukan atau pengeluaran.",
                      );
                    }

                    return Column(
                      children: docs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final type = data['type'] ?? '';

                        final total = (data['total'] is int)
                            ? (data['total'] as int).toDouble()
                            : (data['total'] ?? 0).toDouble();

                        return _transactionCard(
                          title: _transactionTitle(data),
                          value: total,
                          type: type.toString(),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle({required String title, required String subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textGrey,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.24),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -26,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 38,
            bottom: -42,
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.22)),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Colors.white,
                  size: 29,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${getGreeting()},",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.86),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      namaUsaha.isEmpty ? "Memuat usaha..." : namaUsaha,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Kelola transaksi dan laporan usaha",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.84),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.18)),
                ),
                child: const Icon(
                  Icons.notifications_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mainSummaryCard({
    required String title,
    required double value,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: _softShadow(),
        border: Border.all(color: AppColors.primaryBlue.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlue.withOpacity(0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatRupiah.format(value),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallSummaryCard({
    required String title,
    required double value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: color.withOpacity(0.10)),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            formatRupiah.format(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _monthlyCard({
    required String title,
    required double value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        boxShadow: _softShadow(),
        border: Border.all(color: AppColors.border.withOpacity(0.7)),
      ),
      child: Column(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatRupiah.format(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        borderRadius: BorderRadius.circular(23),
        onTap: onTap,
        child: Container(
          height: 96,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            boxShadow: _softShadow(),
            border: Border.all(color: AppColors.border.withOpacity(0.65)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: color, size: 23),
              ),
              const SizedBox(height: 9),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSalesChart() {
    final hasData = chartData.isNotEmpty && chartData.any((e) => e > 0);

    if (!hasData) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _chartHeader(),
            const SizedBox(height: 16),
            _emptyCard(
              icon: Icons.show_chart_rounded,
              title: "Data penjualan belum tersedia",
              subtitle:
                  "Grafik akan muncul setelah ada transaksi pemasukan dalam 7 hari terakhir.",
            ),
          ],
        ),
      );
    }

    final maxData = chartData.reduce((a, b) => a > b ? a : b);
    final maxY = maxData <= 0 ? 100000.0 : maxData * 1.25;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _chartHeader(),

          const SizedBox(height: 18),

          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: AppColors.border.withOpacity(0.7),
                      strokeWidth: 1,
                    );
                  },
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        const days = [
                          "H-6",
                          "H-5",
                          "H-4",
                          "H-3",
                          "H-2",
                          "H-1",
                          "Ini",
                        ];

                        final index = value.toInt();

                        if (index < 0 || index >= days.length) {
                          return const SizedBox();
                        }

                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            days[index],
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textGrey,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    tooltipRoundedRadius: 12,
                    getTooltipItems: (spots) {
                      return spots.map((spot) {
                        return LineTooltipItem(
                          formatRupiah.format(spot.y),
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: chartData.asMap().entries.map((e) {
                      return FlSpot(e.key.toDouble(), e.value);
                    }).toList(),
                    isCurved: true,
                    curveSmoothness: 0.30,
                    barWidth: 3.2,
                    color: AppColors.primaryBlue,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: AppColors.primaryBlue,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primaryBlue.withOpacity(0.24),
                          AppColors.primaryBlue.withOpacity(0.03),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartHeader() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.10),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.insights_rounded,
            color: AppColors.primaryBlue,
            size: 23,
          ),
        ),

        const SizedBox(width: 12),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Grafik Penjualan",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: 3),
              Text(
                "Perkembangan pemasukan 7 hari terakhir",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(99),
          ),
          child: const Text(
            "7 Hari",
            style: TextStyle(
              fontSize: 11,
              color: AppColors.primaryBlue,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  String _transactionTitle(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString();
    final noInv = (data['no_inv'] ?? '').toString();
    final kategori = (data['kategori'] ?? '').toString();
    final namaPihak = (data['namaPihak'] ?? '').toString();

    if (noInv.isNotEmpty) return "Invoice Kasir";
    if (type == 'piutang') return "Piutang Usaha";
    if (type == 'pelunasan_piutang') return "Pelunasan Piutang";
    if (type == 'utang') return "Utang Usaha";
    if (type == 'pelunasan_utang') return "Pelunasan Utang";
    if (type == 'modal') return "Modal";
    if (namaPihak.isNotEmpty) return namaPihak;
    if (kategori.isNotEmpty) return kategori;

    return "Transaksi";
  }

  Color _transactionColor(String type) {
    if (type == 'income') return AppColors.success;
    if (type == 'expense') return AppColors.danger;
    if (type == 'modal') return AppColors.primaryBlue;
    if (type == 'piutang') return Colors.teal;
    if (type == 'pelunasan_piutang') return Colors.indigo;
    if (type == 'utang') return Colors.deepOrange;
    if (type == 'pelunasan_utang') return Colors.purple;
    return AppColors.textGrey;
  }

  IconData _transactionIcon(String type) {
    if (type == 'income') return Icons.arrow_downward_rounded;
    if (type == 'expense') return Icons.arrow_upward_rounded;
    if (type == 'modal') return Icons.account_balance_wallet_rounded;
    if (type == 'piutang') return Icons.request_quote_rounded;
    if (type == 'pelunasan_piutang') return Icons.payments_rounded;
    if (type == 'utang') return Icons.assignment_late_rounded;
    if (type == 'pelunasan_utang') return Icons.account_balance_rounded;
    return Icons.receipt_long_rounded;
  }

  String _transactionPrefix(String type) {
    if (type == 'expense' || type == 'pelunasan_utang') return "-";
    if (type == 'utang') return "";
    return "+";
  }

  Widget _transactionCard({
    required String title,
    required double value,
    required String type,
  }) {
    final color = _transactionColor(type);
    final icon = _transactionIcon(type);
    final prefix = _transactionPrefix(type);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(radius: 20),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: color, size: 21),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _transactionTypeLabel(type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          Text(
            "$prefix ${formatRupiah.format(value)}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  String _transactionTypeLabel(String type) {
    if (type == 'income') return "Pemasukan";
    if (type == 'expense') return "Pengeluaran";
    if (type == 'modal') return "Modal usaha";
    if (type == 'piutang') return "Piutang";
    if (type == 'pelunasan_piutang') return "Pelunasan piutang";
    if (type == 'utang') return "Utang";
    if (type == 'pelunasan_utang') return "Pelunasan utang";
    return "Transaksi usaha";
  }

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primaryBlue, size: 32),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontSize: 12.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingCard({double height = 90}) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: _cardDecoration(),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.primaryBlue),
      ),
    );
  }

  BoxDecoration _cardDecoration({double radius = 24}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: _softShadow(),
      border: Border.all(color: AppColors.border.withOpacity(0.65)),
    );
  }

  List<BoxShadow> _softShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.045),
        blurRadius: 16,
        offset: const Offset(0, 8),
      ),
    ];
  }
}
