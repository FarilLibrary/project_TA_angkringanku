// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:aplikasi_akuntansi_angkringan/screens/laporan/detail_laporan.dart';

import '../../services/export_laporan_service/laporan_service.dart';
import '../../theme/app_colors.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  DateTime selectedMonth = DateTime.now();

  late int tempMonth;
  late int tempYear;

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

  @override
  void initState() {
    super.initState();
    tempMonth = selectedMonth.month;
    tempYear = selectedMonth.year;
  }

  String rupiah(num value) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  String rupiahCompact(num value) {
    final abs = value.abs();

    if (abs >= 1000000) {
      final juta = value / 1000000;
      return "Rp ${juta.toStringAsFixed(juta.abs() >= 10 ? 0 : 1)} jt";
    }

    if (abs >= 1000) {
      final ribu = value / 1000;
      return "Rp ${ribu.toStringAsFixed(ribu.abs() >= 10 ? 0 : 1)} rb";
    }

    return rupiah(value);
  }

  DateTime getStartOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  DateTime getEndOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0, 23, 59, 59);
  }

  double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  String get selectedMonthLabel {
    return "${monthNames[selectedMonth.month - 1]} ${selectedMonth.year}";
  }

  String get fullMonthLabel {
    return DateFormat('MMMM yyyy', 'id_ID').format(selectedMonth);
  }

  Color labaColor(num value) {
    if (value > 0) return AppColors.success;
    if (value < 0) return AppColors.danger;
    return AppColors.textGrey;
  }

  String labaStatus(num value) {
    if (value > 0) return "Untung";
    if (value < 0) return "Rugi";
    return "Impas";
  }

  String laporanInsight(LaporanData data) {
    if (data.transaksi.isEmpty) {
      return "Belum ada transaksi pada periode ini. Laporan akan otomatis terisi setelah pengguna mencatat transaksi.";
    }

    if (data.labaBersih > 0) {
      return "Usaha memperoleh laba bersih pada periode ini. Artinya pendapatan masih lebih besar dibandingkan total biaya usaha.";
    }

    if (data.labaBersih < 0) {
      return "Usaha mengalami rugi pada periode ini. Artinya total biaya usaha masih lebih besar dibandingkan pendapatan.";
    }

    return "Pendapatan dan biaya berada pada posisi seimbang. Usaha belum mencatat laba maupun rugi pada periode ini.";
  }

  void showPeriodBottomSheet() {
    tempMonth = selectedMonth.month;
    tempYear = selectedMonth.year;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.of(context).padding.bottom + 16,
              ),
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 46,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      "Pilih Periode Laporan",
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Tentukan bulan dan tahun laporan yang ingin ditampilkan.",
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 18),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              "Tahun",
                              style: TextStyle(
                                color: AppColors.textDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),

                          yearButton(
                            icon: Icons.remove_rounded,
                            onTap: () {
                              setModalState(() {
                                tempYear--;
                              });
                            },
                          ),

                          Container(
                            width: 82,
                            alignment: Alignment.center,
                            child: Text(
                              tempYear.toString(),
                              style: const TextStyle(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ),

                          yearButton(
                            icon: Icons.add_rounded,
                            onTap: () {
                              setModalState(() {
                                tempYear++;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      "Bulan",
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 10),

                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 12,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 9,
                            crossAxisSpacing: 9,
                            childAspectRatio: 2.55,
                          ),
                      itemBuilder: (context, index) {
                        final month = index + 1;
                        final isSelected = tempMonth == month;

                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              tempMonth = month;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryBlue
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryBlue
                                    : AppColors.border,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                monthNames[index],
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textDark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textGrey,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              "Batal",
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                selectedMonth = DateTime(tempYear, tempMonth);
                              });

                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              "Terapkan",
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget yearButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primaryBlue, size: 20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final start = getStartOfMonth(selectedMonth);
    final end = getEndOfMonth(selectedMonth);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FutureBuilder<LaporanData>(
          future: LaporanService.generate(start, end),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return loadingState();
            }

            if (snapshot.hasError) {
              return errorState(snapshot.error.toString());
            }

            if (!snapshot.hasData) {
              return emptyState();
            }

            final data = snapshot.data!;

            return LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth > 720
                    ? 720.0
                    : constraints.maxWidth;

                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: maxWidth,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          pageHeader(),
                          const SizedBox(height: 16),

                          monthSelector(),
                          const SizedBox(height: 14),

                          insightCard(data),
                          const SizedBox(height: 14),

                          sakButton(),
                          const SizedBox(height: 18),

                          sectionTitle(
                            title: "Ringkasan Utama",
                            subtitle:
                                "Gambaran cepat kondisi keuangan usaha bulan ini.",
                          ),
                          const SizedBox(height: 10),
                          mainSummaryGrid(data),

                          const SizedBox(height: 18),
                          sectionTitle(
                            title: "Laba Rugi",
                            subtitle:
                                "Menjelaskan pendapatan, biaya, dan laba usaha.",
                          ),
                          const SizedBox(height: 10),
                          labaRugiRingkas(data),

                          const SizedBox(height: 18),
                          sectionTitle(
                            title: "Posisi Keuangan",
                            subtitle:
                                "Menjelaskan aset, utang, dan modal usaha.",
                          ),
                          const SizedBox(height: 10),
                          posisiKeuanganRingkas(data),

                          const SizedBox(height: 18),
                          sectionTitle(
                            title: "Akun Keuangan",
                            subtitle:
                                "Ringkasan akun yang terbentuk dari transaksi.",
                          ),
                          const SizedBox(height: 10),
                          bukuKasAkunRingkas(data),

                          const SizedBox(height: 18),
                          sectionTitle(
                            title: "Tren Keuntungan",
                            subtitle:
                                "Perkiraan naik turunnya keuntungan per minggu.",
                          ),
                          const SizedBox(height: 10),
                          trenKeuntungan(data),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget pageHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Laporan Keuangan",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 28,
            ),
          ),
          SizedBox(height: 6),
          Text(
            "Pantau pendapatan, beban, laba, aset, utang, dan modal usaha secara otomatis.",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget monthSelector() {
    return GestureDetector(
      onTap: showPeriodBottomSheet,
      child: Container(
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
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.lightBlue,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.primaryBlue,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Periode Laporan",
                    style: TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    fullMonthLabel,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textGrey,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget insightCard(LaporanData data) {
    final color = labaColor(data.labaBersih);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              data.labaBersih >= 0
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Status Bulan $selectedMonthLabel: ${labaStatus(data.labaBersih)}",
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  laporanInsight(data),
                  style: TextStyle(
                    color: color.withOpacity(0.95),
                    fontSize: 12,
                    height: 1.4,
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

  Widget sakButton() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailLaporanPage(selectedMonth: selectedMonth),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryBlue.withOpacity(0.18),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.description_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Lihat Detail SAK EMKM",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    "Laba rugi, posisi keuangan, CaLK, dan export laporan",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget mainSummaryGrid(LaporanData data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmall = constraints.maxWidth < 390;

        if (isSmall) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: summaryCard(
                      title: "Pendapatan",
                      value: data.pendapatan,
                      icon: Icons.south_west_rounded,
                      color: AppColors.success,
                      tooltip: "Total uang masuk dari penjualan usaha.",
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: summaryCard(
                      title: "Beban",
                      value: data.totalBebanUsaha,
                      icon: Icons.north_east_rounded,
                      color: AppColors.danger,
                      tooltip: "Total biaya usaha pada bulan ini.",
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: summaryCard(
                      title: "Laba Bersih",
                      value: data.labaBersih,
                      icon: Icons.account_balance_wallet_rounded,
                      color: labaColor(data.labaBersih),
                      tooltip:
                          "Laba bersih adalah pendapatan setelah dikurangi semua biaya usaha.",
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: summaryCard(
                      title: "Aset",
                      value: data.totalAset,
                      icon: Icons.account_balance_rounded,
                      color: AppColors.primaryBlue,
                      tooltip:
                          "Total aset terdiri dari kas, bank, dan piutang usaha.",
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child: summaryCard(
                title: "Pendapatan",
                value: data.pendapatan,
                icon: Icons.south_west_rounded,
                color: AppColors.success,
                tooltip: "Total uang masuk dari penjualan usaha.",
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: summaryCard(
                title: "Beban",
                value: data.totalBebanUsaha,
                icon: Icons.north_east_rounded,
                color: AppColors.danger,
                tooltip: "Total biaya usaha pada bulan ini.",
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: summaryCard(
                title: "Laba",
                value: data.labaBersih,
                icon: Icons.account_balance_wallet_rounded,
                color: labaColor(data.labaBersih),
                tooltip:
                    "Laba bersih adalah pendapatan setelah dikurangi semua biaya usaha.",
              ),
            ),
          ],
        );
      },
    );
  }

  Widget sectionTitle({required String title, required String subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textGrey,
            fontSize: 12,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget summaryCard({
    required String title,
    required num value,
    required IconData icon,
    required Color color,
    String? tooltip,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.11),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const Spacer(),
              if (tooltip != null)
                Tooltip(
                  message: tooltip,
                  triggerMode: TooltipTriggerMode.tap,
                  showDuration: const Duration(seconds: 5),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.textLight,
                    size: 17,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            rupiahCompact(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 14.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget whiteCard({required Widget child}) {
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
      child: child,
    );
  }

  Widget miniSection(String title, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7, top: 6),
      child: Row(
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget rowItem(
    String title,
    num value, {
    bool bold = false,
    String? tooltip,
    Color? color,
  }) {
    final valueColor =
        color ??
        (value < 0
            ? AppColors.danger
            : bold
            ? AppColors.textDark
            : AppColors.textGrey);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: bold ? AppColors.textDark : AppColors.textGrey,
                      fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                if (tooltip != null) ...[
                  const SizedBox(width: 4),
                  Tooltip(
                    message: tooltip,
                    triggerMode: TooltipTriggerMode.tap,
                    showDuration: const Duration(seconds: 5),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: AppColors.textLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            rupiah(value),
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: valueColor,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget formulaBox({
    required String text,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.13)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget labaRugiRingkas(LaporanData data) {
    return whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          formulaBox(
            text:
                "Sederhananya: Pendapatan dikurangi bahan baku dan beban usaha akan menghasilkan laba bersih.",
            icon: Icons.lightbulb_outline_rounded,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(height: 10),
          miniSection(
            "PENDAPATAN",
            AppColors.success,
            Icons.south_west_rounded,
          ),
          rowItem(
            "Pendapatan Usaha",
            data.pendapatan,
            tooltip: "Total hasil penjualan atau omzet usaha.",
            color: AppColors.success,
          ),
          const Divider(height: 18),
          miniSection("BEBAN", AppColors.danger, Icons.north_east_rounded),
          rowItem(
            "HPP / Beban Bahan Baku",
            data.hpp,
            tooltip: "Biaya bahan baku yang digunakan untuk membuat produk.",
          ),
          rowItem(
            "Beban Usaha",
            data.totalBebanUsaha,
            tooltip:
                "Total biaya usaha seperti gaji, sewa, listrik, dan operasional lainnya.",
          ),
          const Divider(height: 18),
          rowItem(
            "Laba Kotor",
            data.labaKotor,
            bold: true,
            tooltip: "Laba Kotor = Pendapatan Usaha - HPP.",
            color: labaColor(data.labaKotor),
          ),
          rowItem(
            "Laba Bersih",
            data.labaBersih,
            bold: true,
            tooltip: "Laba Bersih = Laba Kotor - Total Beban Usaha.",
            color: labaColor(data.labaBersih),
          ),
          rowItem(
            "Pajak UMKM 0,5%",
            data.pajak,
            tooltip: "Pajak final UMKM dihitung 0,5% dari omzet.",
          ),
          const Divider(height: 18),
          rowItem(
            "Laba Setelah Pajak",
            data.labaSetelahPajak,
            bold: true,
            tooltip: "Laba bersih setelah dikurangi pajak UMKM.",
            color: labaColor(data.labaSetelahPajak),
          ),
        ],
      ),
    );
  }

  Widget posisiKeuanganRingkas(LaporanData data) {
    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisih = data.totalAset - totalLiabilitasEkuitas;
    final isBalance = selisih.abs() < 1;

    return whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          formulaBox(
            text:
                "Rumus dasarnya: Aset harus dibandingkan dengan Liabilitas + Ekuitas. Jika selisih 0, neraca dianggap seimbang.",
            icon: Icons.balance_rounded,
            color: isBalance ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(height: 10),
          miniSection(
            "ASET",
            AppColors.primaryBlue,
            Icons.account_balance_rounded,
          ),
          rowItem(
            "Kas",
            data.kas,
            tooltip: "Uang tunai yang tersedia pada usaha.",
          ),
          rowItem(
            "Bank",
            data.bank,
            tooltip: "Saldo usaha yang tersimpan di rekening bank.",
          ),
          rowItem(
            "Piutang Usaha",
            data.piutang,
            tooltip:
                "Hak usaha yang masih harus diterima dari pelanggan karena belum dibayar.",
          ),
          const Divider(height: 18),
          rowItem(
            "Total Aset",
            data.totalAset,
            bold: true,
            tooltip: "Total Aset = Kas + Bank + Piutang Usaha.",
            color: AppColors.primaryBlue,
          ),
          const SizedBox(height: 10),
          miniSection(
            "LIABILITAS",
            AppColors.danger,
            Icons.assignment_late_rounded,
          ),
          rowItem(
            "Utang Usaha",
            data.liabilitas,
            tooltip:
                "Kewajiban usaha kepada supplier atau pihak lain yang masih harus dibayar.",
          ),
          const Divider(height: 18),
          rowItem(
            "Total Liabilitas",
            data.liabilitas,
            bold: true,
            tooltip: "Total kewajiban usaha yang masih harus dibayar.",
            color: AppColors.danger,
          ),
          const SizedBox(height: 10),
          miniSection("EKUITAS", AppColors.success, Icons.savings_rounded),
          rowItem(
            "Modal",
            data.modal,
            tooltip: "Uang atau aset yang dimasukkan pemilik ke dalam usaha.",
          ),
          rowItem(
            "Laba Ditahan",
            data.labaDitahan,
            tooltip:
                "Akumulasi laba usaha setelah pajak yang ditahan dalam usaha.",
          ),
          const Divider(height: 18),
          rowItem(
            "Total Ekuitas",
            data.totalEkuitas,
            bold: true,
            tooltip: "Total Ekuitas = Modal + Laba Ditahan.",
            color: AppColors.success,
          ),
          const Divider(height: 18),
          rowItem(
            "Liabilitas + Ekuitas",
            totalLiabilitasEkuitas,
            bold: true,
            tooltip:
                "Total kewajiban dan ekuitas sebagai pembanding dengan total aset.",
          ),
          rowItem(
            "Selisih Neraca",
            selisih,
            bold: true,
            tooltip:
                "Selisih antara Total Aset dan Total Liabilitas + Ekuitas.",
            color: isBalance ? AppColors.success : AppColors.warning,
          ),
        ],
      ),
    );
  }

  Widget bukuKasAkunRingkas(LaporanData data) {
    return whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          formulaBox(
            text:
                "Bagian ini membantu melihat akun apa saja yang terbentuk dari transaksi pengguna.",
            icon: Icons.account_tree_rounded,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(height: 10),
          miniSection(
            "AKUN LABA RUGI",
            AppColors.primaryBlue,
            Icons.receipt_long_rounded,
          ),
          rowItem(
            "Pendapatan Usaha",
            data.pendapatan,
            tooltip: "Total pemasukan dari penjualan usaha.",
          ),
          rowItem(
            "Beban Bahan Baku",
            data.hpp,
            tooltip: "Biaya bahan utama yang digunakan untuk membuat produk.",
          ),
          if (data.bebanOperasional.isEmpty)
            rowItem("Beban Operasional", 0, tooltip: "Biaya operasional usaha.")
          else
            ...data.bebanOperasional.entries.map(
              (e) => rowItem(
                "Beban ${e.key}",
                e.value,
                tooltip: "Bagian dari beban operasional usaha.",
              ),
            ),
          rowItem(
            "Beban Sewa",
            data.bebanSewa,
            tooltip: "Biaya sewa tempat usaha pada periode laporan.",
          ),
          const Divider(height: 18),
          miniSection(
            "AKUN POSISI KEUANGAN",
            AppColors.success,
            Icons.account_balance_wallet_rounded,
          ),
          rowItem("Kas", data.kas, tooltip: "Uang tunai yang dimiliki usaha."),
          rowItem(
            "Bank",
            data.bank,
            tooltip: "Saldo usaha yang tersimpan di rekening bank.",
          ),
          rowItem(
            "Piutang Usaha",
            data.piutang,
            tooltip: "Uang yang masih harus diterima dari pelanggan.",
          ),
          rowItem(
            "Utang Usaha",
            data.liabilitas,
            tooltip:
                "Kewajiban usaha yang masih harus dibayar kepada supplier atau pihak lain.",
          ),
          rowItem(
            "Modal",
            data.modal,
            tooltip: "Dana atau aset yang dimasukkan pemilik ke usaha.",
          ),
          rowItem(
            "Laba Ditahan",
            data.labaDitahan,
            tooltip: "Akumulasi laba usaha yang ditahan dalam usaha.",
          ),
        ],
      ),
    );
  }

  Widget trenKeuntungan(LaporanData data) {
    final List<double> weekly = [0, 0, 0, 0];

    for (var trx in data.transaksi) {
      final ts = trx['createdAt'];
      if (ts == null) continue;

      DateTime date;
      try {
        date = ts.toDate();
      } catch (_) {
        continue;
      }

      final day = date.day;

      int index;
      if (day <= 7) {
        index = 0;
      } else if (day <= 14) {
        index = 1;
      } else if (day <= 21) {
        index = 2;
      } else {
        index = 3;
      }

      final type = trx['type'];
      final total = toDouble(trx['total']);

      if (type == "income") {
        weekly[index] += total;
      } else if (type == "expense") {
        weekly[index] -= total;
      }
    }

    final maxValue = weekly
        .map((e) => e.abs())
        .fold<double>(0, (prev, e) => e > prev ? e : prev);

    return whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          formulaBox(
            text:
                "Grafik ini hanya menghitung transaksi pendapatan dan beban. Modal, utang, piutang, dan pelunasan tidak dihitung sebagai keuntungan.",
            icon: Icons.bar_chart_rounded,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(height: 12),
          if (data.transaksi.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                "Belum ada transaksi pada periode ini.",
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            SizedBox(
              height: 210,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(4, (index) {
                  final value = weekly[index];
                  final height = maxValue == 0
                      ? 24.0
                      : ((value.abs() / maxValue) * 104).clamp(24.0, 112.0);

                  final isPositive = value >= 0;
                  final color = isPositive
                      ? AppColors.success
                      : AppColors.danger;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 34,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                rupiahCompact(value),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: height,
                            width: 30,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "M${index + 1}",
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            index == 0
                                ? "1-7"
                                : index == 1
                                ? "8-14"
                                : index == 2
                                ? "15-21"
                                : "22-akhir",
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AppColors.textGrey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget loadingState() {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primaryBlue),
    );
  }

  Widget emptyState() {
    return const Center(
      child: Text(
        "Data laporan belum tersedia",
        style: TextStyle(
          color: AppColors.textGrey,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget errorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Container(
          padding: const EdgeInsets.all(16),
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
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Terjadi kesalahan saat mengambil laporan.\n$error",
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
        ),
      ),
    );
  }
}
