// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/export_laporan_service/excel_service.dart';
import '../../services/export_laporan_service/laporan_service.dart';
import '../../services/export_laporan_service/pdf_service.dart';
import '../../theme/app_colors.dart';

class DetailLaporanPage extends StatefulWidget {
  final DateTime selectedMonth;

  const DetailLaporanPage({super.key, required this.selectedMonth});

  @override
  State<DetailLaporanPage> createState() => _DetailLaporanPageState();
}

class _DetailLaporanPageState extends State<DetailLaporanPage> {
  String selectedTab = "laba";

  bool isExporting = false;

  DateTime getStartOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  DateTime getEndOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0, 23, 59, 59);
  }

  DateTime getStartOfYear(int year) {
    return DateTime(year, 1, 1);
  }

  DateTime getEndOfYear(int year) {
    return DateTime(year, 12, 31, 23, 59, 59);
  }

  String rupiah(num value) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  String periodeBulan(DateTime date) {
    return DateFormat('MMMM yyyy', 'id_ID').format(date);
  }

  String periodeFileBulan(DateTime date) {
    return DateFormat('MMMM_yyyy', 'id_ID').format(date).toLowerCase();
  }

  String tanggalExportLabel() {
    return DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.now());
  }

  String sanitizeFileName(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s_-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
  }

  String buildFileName({
    required String periode,
    required String namaUsaha,
    required String extension,
  }) {
    final cleanPeriode = sanitizeFileName(periode);
    final cleanUsaha = sanitizeFileName(namaUsaha).isEmpty
        ? "usaha"
        : sanitizeFileName(namaUsaha);

    return "laporan_sakemkm_${cleanPeriode}_$cleanUsaha.$extension";
  }

  Color valueColor(num value) {
    if (value > 0) return AppColors.textDark;
    if (value < 0) return AppColors.danger;
    return AppColors.textGrey;
  }

  Color labaColor(num value) {
    if (value > 0) return AppColors.success;
    if (value < 0) return AppColors.danger;
    return AppColors.textGrey;
  }

  String labaStatus(num value) {
    if (value > 0) return "Laba";
    if (value < 0) return "Rugi";
    return "Impas";
  }

  Future<_DetailLaporanBundle> loadDetailData(
    DateTime start,
    DateTime end,
  ) async {
    final data = await LaporanService.generate(start, end);
    final usahaInfo = await getUsahaInfo();

    return _DetailLaporanBundle(
      data: data,
      namaUsaha: usahaInfo["namaUsaha"] ?? "Usaha Anda",
      namaUser: usahaInfo["namaUser"] ?? "-",
    );
  }

  Future<Map<String, String>> getUsahaInfo() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        return {"namaUsaha": "Usaha Anda", "namaUser": "-"};
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data() ?? {};

      return {
        "namaUsaha": (data['namaUsaha'] ?? "Usaha Anda").toString(),
        "namaUser": (data['namaUser'] ?? "-").toString(),
      };
    } catch (_) {
      return {"namaUsaha": "Usaha Anda", "namaUser": "-"};
    }
  }

  Future<File> copyWithExportName({
    required File sourceFile,
    required String fileName,
    required bool toDownload,
  }) async {
    Directory targetDir;

    final downloadDir = Directory('/storage/emulated/0/Download');

    if (toDownload && await downloadDir.exists()) {
      targetDir = downloadDir;
    } else {
      targetDir = sourceFile.parent;
    }

    final targetFile = File("${targetDir.path}/$fileName");

    if (await targetFile.exists()) {
      await targetFile.delete();
    }

    return sourceFile.copy(targetFile.path);
  }

  Future<void> runExport({
    required bool yearly,
    required bool pdf,
    required bool share,
    required int selectedYear,
    required String namaUsaha,
  }) async {
    if (isExporting) return;

    setState(() {
      isExporting = true;
    });

    try {
      final start = yearly
          ? getStartOfYear(selectedYear)
          : getStartOfMonth(widget.selectedMonth);

      final end = yearly
          ? getEndOfYear(selectedYear)
          : getEndOfMonth(widget.selectedMonth);

      final data = await LaporanService.generate(start, end);

      final sourceFile = pdf
          ? await PdfService.generatePdf(
              data,
              start,
              isTahunan: yearly,
              namaUsahaOverride: namaUsaha,
            )
          : await ExcelService.generateExcel(
              data,
              start,
              isTahunan: yearly,
              namaUsahaOverride: namaUsaha,
            );

      final periode = yearly
          ? selectedYear.toString()
          : periodeFileBulan(widget.selectedMonth);

      final fileName = buildFileName(
        periode: periode,
        namaUsaha: namaUsaha,
        extension: pdf ? "pdf" : "xlsx",
      );

      final finalFile = await copyWithExportName(
        sourceFile: sourceFile,
        fileName: fileName,
        toDownload: !share,
      );

      if (share) {
        if (pdf) {
          await PdfService.sharePdf(finalFile);
        } else {
          await ExcelService.shareExcel(finalFile);
        }
      } else {
        showSnackBar("Laporan berhasil disimpan: $fileName");
      }
    } catch (e, stackTrace) {
      debugPrint("========== ERROR EXPORT LAPORAN ==========");
      debugPrint("ERROR: $e");
      debugPrint("STACK TRACE: $stackTrace");
      debugPrint("===========================================");

      showSnackBar("Export gagal: $e");
    } finally {
      if (mounted) {
        setState(() {
          isExporting = false;
        });
      }
    }
  }

  void showSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void showExportBottomSheet({required String namaUsaha}) {
    bool yearly = false;
    int selectedYear = widget.selectedMonth.year;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final periodeLabel = yearly
                ? "Tahun $selectedYear"
                : periodeBulan(widget.selectedMonth);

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
                      "Export Laporan",
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$namaUsaha • $periodeLabel",
                      style: const TextStyle(
                        color: AppColors.textGrey,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: exportPeriodChip(
                              title: "Bulanan",
                              subtitle: periodeBulan(widget.selectedMonth),
                              active: !yearly,
                              onTap: () {
                                setModalState(() {
                                  yearly = false;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: exportPeriodChip(
                              title: "Tahunan",
                              subtitle: selectedYear.toString(),
                              active: yearly,
                              onTap: () {
                                setModalState(() {
                                  yearly = true;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (yearly) ...[
                      const SizedBox(height: 14),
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
                                "Tahun Laporan",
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
                                  selectedYear--;
                                });
                              },
                            ),
                            Container(
                              width: 82,
                              alignment: Alignment.center,
                              child: Text(
                                selectedYear.toString(),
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
                                  selectedYear++;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: exportActionButton(
                            title: "Download PDF",
                            icon: Icons.picture_as_pdf_rounded,
                            color: AppColors.danger,
                            onTap: () {
                              Navigator.pop(context);
                              runExport(
                                yearly: yearly,
                                pdf: true,
                                share: false,
                                selectedYear: selectedYear,
                                namaUsaha: namaUsaha,
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: exportActionButton(
                            title: "Bagikan PDF",
                            icon: Icons.ios_share_rounded,
                            color: AppColors.primaryBlue,
                            onTap: () {
                              Navigator.pop(context);
                              runExport(
                                yearly: yearly,
                                pdf: true,
                                share: true,
                                selectedYear: selectedYear,
                                namaUsaha: namaUsaha,
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: exportActionButton(
                            title: "Download Excel",
                            icon: Icons.table_chart_rounded,
                            color: AppColors.success,
                            onTap: () {
                              Navigator.pop(context);
                              runExport(
                                yearly: yearly,
                                pdf: false,
                                share: false,
                                selectedYear: selectedYear,
                                namaUsaha: namaUsaha,
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: exportActionButton(
                            title: "Bagikan Excel",
                            icon: Icons.share_rounded,
                            color: AppColors.warning,
                            onTap: () {
                              Navigator.pop(context);
                              runExport(
                                yearly: yearly,
                                pdf: false,
                                share: true,
                                selectedYear: selectedYear,
                                namaUsaha: namaUsaha,
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      "Nama file otomatis menggunakan periode dan nama usaha sebagai penanda pemilik laporan.",
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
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

  Widget exportPeriodChip({
    required String title,
    required String subtitle,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryBlue : AppColors.inputFill,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: active ? AppColors.primaryBlue : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: active ? Colors.white : AppColors.textDark,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: active ? Colors.white70 : AppColors.textGrey,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget exportActionButton({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 7),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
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
    final start = getStartOfMonth(widget.selectedMonth);
    final end = getEndOfMonth(widget.selectedMonth);
    final periode = periodeBulan(start);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        title: const Text(
          "Detail Laporan",
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w900,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (isExporting)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 21,
                  height: 21,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.3,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: FutureBuilder<_DetailLaporanBundle>(
        future: loadDetailData(start, end),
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

          final bundle = snapshot.data!;
          final data = bundle.data;

          return LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth > 760
                  ? 760.0
                  : constraints.maxWidth;

              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: maxWidth,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                          child: Column(
                            children: [
                              formalHeader(
                                namaUsaha: bundle.namaUsaha,
                                namaUser: bundle.namaUser,
                                periode: periode,
                              ),
                              const SizedBox(height: 12),

                              exportCard(
                                namaUsaha: bundle.namaUsaha,
                                periode: periode,
                              ),
                              const SizedBox(height: 12),

                              tabBarFormal(),
                              const SizedBox(height: 12),

                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                child: selectedTab == "laba"
                                    ? labaRugiView(
                                        data: data,
                                        periode: periode,
                                        namaUsaha: bundle.namaUsaha,
                                      )
                                    : selectedTab == "neraca"
                                    ? posisiKeuanganView(
                                        data: data,
                                        periode: periode,
                                        namaUsaha: bundle.namaUsaha,
                                      )
                                    : calkView(
                                        data: data,
                                        periode: periode,
                                        namaUsaha: bundle.namaUsaha,
                                        namaUser: bundle.namaUser,
                                      ),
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
        },
      ),
    );
  }

  Widget formalHeader({
    required String namaUsaha,
    required String namaUser,
    required String periode,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFD9DEE8)),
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
          Text(
            namaUsaha.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 18,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            "LAPORAN KEUANGAN USAHA",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Periode $periode",
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFD9DEE8)),
          const SizedBox(height: 12),

          infoLine("Pemilik/Akun", namaUser),
          infoLine("Mata Uang", "Rupiah"),
          infoLine("Tanggal Export", tanggalExportLabel()),
          infoLine("Dasar Penyajian", "Mengacu pada struktur dasar SAK EMKM"),
        ],
      ),
    );
  }

  Widget infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const Text(
            ": ",
            style: TextStyle(
              color: AppColors.textGrey,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget exportCard({required String namaUsaha, required String periode}) {
    return InkWell(
      onTap: () => showExportBottomSheet(namaUsaha: namaUsaha),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFF1F2937),
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.09),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(
                Icons.file_download_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Export / Bagikan Laporan",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    "PDF dan Excel • $periode",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white70,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget tabBarFormal() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EDF5),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFD9DEE8)),
      ),
      child: Row(
        children: [
          tabButton("laba", "Laba Rugi"),
          tabButton("neraca", "Posisi Keuangan"),
          tabButton("calk", "CaLK"),
        ],
      ),
    );
  }

  Widget tabButton(String value, String title) {
    final isActive = selectedTab == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedTab = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isActive ? const Color(0xFFD9DEE8) : Colors.transparent,
            ),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isActive ? AppColors.textDark : AppColors.textGrey,
                fontWeight: FontWeight.w900,
                fontSize: 11.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget reportPaper({
    required String title,
    required String periode,
    required String namaUsaha,
    required Widget child,
  }) {
    return Container(
      key: ValueKey(title),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFD9DEE8)),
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
          Text(
            namaUsaha.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 14,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 15,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Periode $periode",
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFD9DEE8)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 7),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w900,
            fontSize: 12.5,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  Widget reportRow(
    String title,
    num value, {
    bool bold = false,
    bool indent = false,
    Color? customColor,
  }) {
    final color = customColor ?? valueColor(value);

    return Padding(
      padding: EdgeInsets.only(top: 6, bottom: 6, left: indent ? 14 : 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: bold ? AppColors.textDark : AppColors.textGrey,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            rupiah(value),
            textAlign: TextAlign.right,
            style: TextStyle(
              color: color,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget reportNote({
    required String text,
    required IconData icon,
    Color color = AppColors.primaryBlue,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 11.7,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget labaRugiView({
    required LaporanData data,
    required String periode,
    required String namaUsaha,
  }) {
    return reportPaper(
      title: "LAPORAN LABA RUGI",
      periode: periode,
      namaUsaha: namaUsaha,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle("PENDAPATAN"),
          reportRow(
            "Pendapatan Usaha",
            data.pendapatan,
            customColor: AppColors.textDark,
          ),

          sectionTitle("HARGA POKOK PENJUALAN"),
          reportRow(
            "Beban Bahan Baku",
            data.hpp,
            customColor: AppColors.textDark,
          ),

          const Divider(height: 20, color: Color(0xFFD9DEE8)),
          reportRow(
            "LABA KOTOR",
            data.labaKotor,
            bold: true,
            customColor: labaColor(data.labaKotor),
          ),

          sectionTitle("BEBAN USAHA"),
          if (data.bebanOperasional.isEmpty)
            reportRow("Beban Operasional", 0, indent: true)
          else
            ...data.bebanOperasional.entries.map(
              (e) => reportRow("Beban ${e.key}", e.value, indent: true),
            ),
          reportRow("Beban Sewa", data.bebanSewa, indent: true),

          const Divider(height: 20, color: Color(0xFFD9DEE8)),
          reportRow("TOTAL BEBAN USAHA", data.totalBebanUsaha, bold: true),

          const Divider(height: 20, color: Color(0xFFD9DEE8)),
          reportRow(
            "LABA BERSIH",
            data.labaBersih,
            bold: true,
            customColor: labaColor(data.labaBersih),
          ),

          sectionTitle("PAJAK"),
          reportRow("Pajak UMKM 0,5%", data.pajak),

          const Divider(height: 20, color: Color(0xFFD9DEE8)),
          reportRow(
            "LABA SETELAH PAJAK",
            data.labaSetelahPajak,
            bold: true,
            customColor: labaColor(data.labaSetelahPajak),
          ),

          reportNote(
            icon: Icons.info_outline_rounded,
            text:
                "Laporan laba rugi menunjukkan kinerja usaha selama periode berjalan melalui pendapatan, beban, dan laba setelah pajak.",
          ),
        ],
      ),
    );
  }

  Widget posisiKeuanganView({
    required LaporanData data,
    required String periode,
    required String namaUsaha,
  }) {
    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisihNeraca = data.totalAset - totalLiabilitasEkuitas;
    final isBalance = selisihNeraca.abs() < 1;

    return reportPaper(
      title: "LAPORAN POSISI KEUANGAN",
      periode: periode,
      namaUsaha: namaUsaha,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle("ASET"),
          reportRow("Kas", data.kas, indent: true),
          reportRow("Bank", data.bank, indent: true),
          reportRow("Piutang Usaha", data.piutang, indent: true),

          const Divider(height: 20, color: Color(0xFFD9DEE8)),
          reportRow(
            "TOTAL ASET",
            data.totalAset,
            bold: true,
            customColor: AppColors.primaryBlue,
          ),

          sectionTitle("LIABILITAS"),
          reportRow("Utang Usaha", data.utangUsaha, indent: true),
          reportRow("Utang Pajak UMKM", data.utangPajak, indent: true),

          const Divider(height: 20, color: Color(0xFFD9DEE8)),
          reportRow(
            "TOTAL LIABILITAS",
            data.liabilitas,
            bold: true,
            customColor: AppColors.danger,
          ),

          sectionTitle("EKUITAS"),
          reportRow("Modal", data.modal, indent: true),
          reportRow("Laba Ditahan", data.labaDitahan, indent: true),

          const Divider(height: 20, color: Color(0xFFD9DEE8)),
          reportRow(
            "TOTAL EKUITAS",
            data.totalEkuitas,
            bold: true,
            customColor: AppColors.success,
          ),

          const Divider(height: 24, color: Color(0xFFB8C0CC)),
          reportRow(
            "TOTAL LIABILITAS + EKUITAS",
            totalLiabilitasEkuitas,
            bold: true,
          ),
          reportRow(
            "SELISIH NERACA",
            selisihNeraca,
            bold: true,
            customColor: isBalance ? AppColors.success : AppColors.warning,
          ),

          reportNote(
            icon: isBalance
                ? Icons.check_circle_outline_rounded
                : Icons.warning_amber_rounded,
            color: isBalance ? AppColors.success : AppColors.warning,
            text: isBalance
                ? "Status neraca seimbang. Total aset sama dengan total liabilitas dan ekuitas."
                : "Neraca belum seimbang. Selisih dapat terjadi karena data input atau pemetaan transaksi perlu dicek kembali.",
          ),

          reportNote(
            icon: Icons.info_outline_rounded,
            color: AppColors.primaryBlue,
            text:
                "Piutang usaha disajikan sebagai aset karena merupakan hak usaha yang masih harus diterima. Utang usaha dan utang pajak disajikan sebagai liabilitas karena merupakan kewajiban yang masih harus dibayar.",
          ),
        ],
      ),
    );
  }

  Widget calkView({
    required LaporanData data,
    required String periode,
    required String namaUsaha,
    required String namaUser,
  }) {
    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisihNeraca = data.totalAset - totalLiabilitasEkuitas;

    return reportPaper(
      title: "CATATAN ATAS LAPORAN KEUANGAN",
      periode: periode,
      namaUsaha: namaUsaha,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          calkSection(
            number: "1",
            title: "UMUM",
            child: Text(
              "Laporan keuangan ini disusun untuk $namaUsaha pada periode $periode. Informasi dalam laporan bersumber dari transaksi usaha yang dicatat melalui aplikasi, baik transaksi kasir maupun transaksi manual.",
              style: paragraphStyle(),
            ),
          ),

          calkSection(
            number: "2",
            title: "DASAR PENYUSUNAN",
            child: Text(
              "Laporan ini disusun dengan mengacu pada struktur dasar SAK EMKM, yaitu laporan posisi keuangan, laporan laba rugi, dan catatan atas laporan keuangan. Penyajian laporan menggunakan mata uang Rupiah.",
              style: paragraphStyle(),
            ),
          ),

          calkSection(
            number: "3",
            title: "IKHTISAR KEBIJAKAN PENCATATAN",
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                numberedParagraph(
                  number: "1",
                  title: "Pendapatan Usaha",
                  text:
                      "Pendapatan usaha dicatat berdasarkan transaksi penjualan dari mode kasir dan pencatatan manual yang tersimpan pada aplikasi.",
                ),
                numberedParagraph(
                  number: "2",
                  title: "Beban Usaha",
                  text:
                      "Beban usaha dicatat berdasarkan transaksi pengeluaran yang diinput pengguna, seperti beban bahan baku, beban operasional, dan beban sewa.",
                ),
                numberedParagraph(
                  number: "3",
                  title: "Kas dan Bank",
                  text:
                      "Kas dan bank disajikan berdasarkan akun atau sumber dana yang dipilih pengguna pada saat transaksi dicatat.",
                ),
                numberedParagraph(
                  number: "4",
                  title: "Piutang dan Utang Usaha",
                  text:
                      "Piutang usaha dicatat ketika terdapat hak usaha yang belum diterima pembayarannya. Utang usaha dicatat ketika terdapat kewajiban usaha kepada supplier atau pihak lain yang belum dilunasi.",
                ),
                numberedParagraph(
                  number: "5",
                  title: "Pajak UMKM",
                  text:
                      "Pajak UMKM pada laporan ini disajikan sebagai simulasi PPh Final UMKM sebesar 0,5% dari pendapatan bruto pada periode laporan, dengan mengacu pada ketentuan PP Nomor 55 Tahun 2022.",
                ),
                numberedParagraph(
                  number: "6",
                  title: "Selisih Neraca",
                  text:
                      "Selisih neraca digunakan sebagai indikator pengecekan keseimbangan laporan posisi keuangan. Nilai selisih idealnya Rp0 karena dalam persamaan dasar akuntansi, total aset harus sama dengan total liabilitas ditambah ekuitas.",
                ),
              ],
            ),
          ),

          calkSection(
            number: "4",
            title: "PENJELASAN POS LAPORAN KEUANGAN",
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                posExplanation(
                  number: "1",
                  title: "Pendapatan Usaha",
                  amount: data.pendapatan,
                  text:
                      "Pendapatan usaha merupakan hasil penjualan dan pemasukan utama yang dicatat selama periode laporan.",
                ),
                posExplanation(
                  number: "2",
                  title: "Beban Bahan Baku / HPP",
                  amount: data.hpp,
                  text:
                      "Beban bahan baku atau HPP merupakan biaya bahan utama yang digunakan dalam kegiatan penjualan usaha.",
                ),
                posExplanation(
                  number: "3",
                  title: "Beban Operasional",
                  amount: data.totalBebanUsaha,
                  text:
                      "Beban operasional merupakan biaya yang mendukung kegiatan usaha, seperti listrik, gaji, internet, transport, dan biaya operasional lain yang tercatat.",
                ),
                posExplanation(
                  number: "4",
                  title: "Beban Sewa",
                  amount: data.bebanSewa,
                  text:
                      "Beban sewa merupakan biaya sewa tempat usaha yang dicatat pada periode laporan.",
                ),
                posExplanation(
                  number: "5",
                  title: "Kas dan Bank",
                  amount: data.kas + data.bank,
                  text:
                      "Kas dan bank menunjukkan dana usaha yang tersedia berdasarkan transaksi yang telah dicatat pada aplikasi.",
                ),
                posExplanation(
                  number: "6",
                  title: "Piutang Usaha",
                  amount: data.piutang,
                  text:
                      "Piutang usaha menunjukkan hak usaha yang masih harus diterima dari pelanggan atau pihak lain.",
                ),
                posExplanation(
                  number: "7",
                  title: "Utang Usaha",
                  amount: data.utangUsaha,
                  text:
                      "Utang usaha menunjukkan kewajiban kepada supplier atau pihak lain yang masih harus dibayar.",
                ),
                posExplanation(
                  number: "8",
                  title: "Utang Pajak UMKM",
                  amount: data.utangPajak,
                  text:
                      "Utang pajak UMKM merupakan estimasi kewajiban pajak berdasarkan perhitungan omzet pada periode laporan.",
                ),
                posExplanation(
                  number: "9",
                  title: "Modal",
                  amount: data.modal,
                  text:
                      "Modal merupakan dana atau aset yang dimasukkan pemilik ke dalam usaha.",
                ),
                posExplanation(
                  number: "10",
                  title: "Laba Ditahan",
                  amount: data.labaDitahan,
                  text:
                      "Laba ditahan merupakan akumulasi hasil usaha yang masih berada di dalam usaha berdasarkan data transaksi yang tercatat.",
                ),
                posExplanation(
                  number: "11",
                  title: "Ekuitas",
                  amount: data.totalEkuitas,
                  text:
                      "Ekuitas menunjukkan hak pemilik atas aset usaha setelah dikurangi kewajiban.",
                ),
              ],
            ),
          ),

          calkSection(
            number: "5",
            title: "ANALISIS DAN PENJELASAN LAPORAN KEUANGAN",
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                analysisBlock(
                  number: "1",
                  title: "Laporan Laba Rugi",
                  opening: labaRugiOpening(data, periode),
                  points: labaRugiPoints(data),
                  closing: labaRugiClosing(data, periode),
                ),
                analysisBlock(
                  number: "2",
                  title: "Laporan Posisi Keuangan",
                  opening: posisiKeuanganOpening(data, periode),
                  points: posisiKeuanganPoints(
                    data,
                    totalLiabilitasEkuitas,
                    selisihNeraca,
                  ),
                  closing: posisiKeuanganClosing(selisihNeraca),
                ),
                analysisBlock(
                  number: "3",
                  title: "Asumsi dan Kebijakan Akuntansi",
                  opening: [
                    normalSpan(
                      "Laporan ini disusun berdasarkan data transaksi yang tercatat pada aplikasi. ",
                    ),
                  ],
                  points: const [],
                  closing: [
                    normalSpan(
                      "Penyusunan laporan mengikuti kebijakan pencatatan yang diterapkan oleh pelaku usaha dan disajikan melalui pendekatan struktur dasar ",
                    ),
                    boldSpan("SAK EMKM"),
                    normalSpan("."),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFD9DEE8)),
          const SizedBox(height: 10),

          const Text(
            "Catatan ini dihasilkan secara otomatis berdasarkan data transaksi yang tersedia pada aplikasi.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 11.5,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  TextStyle paragraphStyle() {
    return const TextStyle(
      color: AppColors.textDark,
      fontSize: 12.3,
      height: 1.5,
      fontWeight: FontWeight.w600,
    );
  }

  Widget calkSection({
    required String number,
    required String title,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$number. $title",
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 13,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget numberedParagraph({
    required String number,
    required String title,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Text(
              "$number.",
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w900,
                fontSize: 12.3,
                height: 1.45,
              ),
            ),
          ),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: paragraphStyle(),
                children: [
                  TextSpan(
                    text: "$title. ",
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget posExplanation({
    required String number,
    required String title,
    required num amount,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "$number. ",
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 12.3,
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                rupiah(amount),
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: valueColor(amount),
                  fontWeight: FontWeight.w900,
                  fontSize: 12.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.textGrey,
              fontWeight: FontWeight.w600,
              fontSize: 11.7,
              height: 1.42,
            ),
          ),
        ],
      ),
    );
  }

  Widget analysisBlock({
    required String number,
    required String title,
    required List<InlineSpan> opening,
    required List<String> points,
    required List<InlineSpan> closing,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$number. $title",
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 12.6,
            ),
          ),
          const SizedBox(height: 8),

          RichText(
            text: TextSpan(style: analysisTextStyle(), children: opening),
          ),

          if (points.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...points.map((item) => analysisBullet(item)),
          ],

          const SizedBox(height: 7),

          RichText(
            text: TextSpan(style: analysisTextStyle(), children: closing),
          ),
        ],
      ),
    );
  }

  TextStyle analysisTextStyle() {
    return const TextStyle(
      color: AppColors.textDark,
      fontSize: 12,
      height: 1.45,
      fontWeight: FontWeight.w500,
    );
  }

  TextSpan boldSpan(String text) {
    return TextSpan(
      text: text,
      style: const TextStyle(
        color: AppColors.textDark,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  TextSpan normalSpan(String text) {
    return TextSpan(text: text);
  }

  Widget analysisBullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "• ",
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 12,
                height: 1.42,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<InlineSpan> labaRugiOpening(LaporanData data, String periode) {
    if (data.labaSetelahPajak > 0) {
      return [
        normalSpan("Laporan laba rugi pada periode $periode menunjukkan "),
        boldSpan("laba setelah pajak sebesar ${rupiah(data.labaSetelahPajak)}"),
        normalSpan(" karena:"),
      ];
    }

    if (data.labaSetelahPajak < 0) {
      return [
        normalSpan("Laporan laba rugi pada periode $periode menunjukkan "),
        boldSpan(
          "rugi setelah pajak sebesar ${rupiah(data.labaSetelahPajak.abs())}",
        ),
        normalSpan(" karena:"),
      ];
    }

    return [
      normalSpan("Laporan laba rugi pada periode $periode menunjukkan "),
      boldSpan("posisi impas"),
      normalSpan(" karena:"),
    ];
  }

  List<String> labaRugiPoints(LaporanData data) {
    final totalBeban = data.hpp + data.totalBebanUsaha;

    return [
      "Pendapatan usaha tercatat sebesar ${rupiah(data.pendapatan)}.",
      "Total beban tercatat sebesar ${rupiah(totalBeban)}, yang terdiri dari beban bahan baku/HPP sebesar ${rupiah(data.hpp)}, beban operasional sebesar ${rupiah(data.totalBebanUsaha)}, dan beban sewa sebesar ${rupiah(data.bebanSewa)}.",
      if (data.labaSetelahPajak > 0)
        "Pendapatan usaha lebih tinggi dibandingkan total beban, sehingga usaha memperoleh laba pada periode ini."
      else if (data.labaSetelahPajak < 0)
        "Total beban lebih tinggi dibandingkan pendapatan usaha, sehingga usaha mengalami kerugian pada periode ini."
      else
        "Pendapatan usaha dan total beban berada pada posisi seimbang.",
    ];
  }

  List<InlineSpan> labaRugiClosing(LaporanData data, String periode) {
    if (data.labaSetelahPajak > 0) {
      return [
        normalSpan("Berdasarkan data tersebut, usaha memperoleh laba karena "),
        boldSpan(
          "pendapatan yang dihasilkan lebih besar daripada biaya yang dikeluarkan",
        ),
        normalSpan(" selama periode $periode."),
      ];
    }

    if (data.labaSetelahPajak < 0) {
      return [
        normalSpan(
          "Berdasarkan data tersebut, usaha mengalami kerugian yang disebabkan oleh ",
        ),
        boldSpan("biaya yang lebih besar daripada pendapatan yang dihasilkan"),
        normalSpan(" selama periode $periode."),
      ];
    }

    return [
      normalSpan(
        "Berdasarkan data tersebut, usaha berada dalam kondisi impas karena ",
      ),
      boldSpan("pendapatan dan beban berada pada jumlah yang seimbang"),
      normalSpan(" selama periode $periode."),
    ];
  }

  String labaRugiAnalysisText(LaporanData data, String periode) {
    final totalBeban = data.hpp + data.totalBebanUsaha;
    final status = data.labaSetelahPajak > 0
        ? "laba setelah pajak"
        : data.labaSetelahPajak < 0
        ? "rugi setelah pajak"
        : "posisi impas";

    final nilaiLabaRugi = data.labaSetelahPajak.abs();

    if (data.labaSetelahPajak > 0) {
      return "Laporan laba rugi untuk periode $periode menunjukkan $status sebesar ${rupiah(nilaiLabaRugi)}. Laba ini terjadi karena pendapatan usaha sebesar ${rupiah(data.pendapatan)} lebih tinggi dibandingkan total beban sebesar ${rupiah(totalBeban)}. Beban tersebut terdiri dari beban bahan baku/HPP sebesar ${rupiah(data.hpp)}, beban operasional sebesar ${rupiah(data.totalBebanUsaha)}, dan beban sewa sebesar ${rupiah(data.bebanSewa)}.";
    }

    if (data.labaSetelahPajak < 0) {
      return "Laporan laba rugi untuk periode $periode menunjukkan $status sebesar ${rupiah(nilaiLabaRugi)}. Kerugian ini terjadi karena total beban sebesar ${rupiah(totalBeban)} lebih tinggi dibandingkan pendapatan usaha sebesar ${rupiah(data.pendapatan)}. Berdasarkan informasi tersebut, usaha mengalami kerugian yang disebabkan oleh biaya yang lebih besar daripada pendapatan yang dihasilkan selama periode $periode.";
    }

    return "Laporan laba rugi untuk periode $periode menunjukkan posisi impas. Kondisi ini terjadi karena pendapatan usaha sebesar ${rupiah(data.pendapatan)} berada pada jumlah yang seimbang dengan total beban sebesar ${rupiah(totalBeban)}.";
  }

  String posisiKeuanganAnalysisText(
    LaporanData data,
    String periode,
    num totalLiabilitasEkuitas,
    num selisihNeraca,
  ) {
    final balanceText = selisihNeraca.abs() < 1
        ? "Selisih neraca sebesar Rp 0 menunjukkan bahwa total aset telah seimbang dengan total liabilitas dan ekuitas."
        : "Selisih neraca sebesar ${rupiah(selisihNeraca)} menunjukkan adanya perbedaan antara total aset dan total liabilitas ditambah ekuitas, sehingga data transaksi atau pemetaan akun perlu diperiksa kembali.";

    return "Pada periode $periode, total aset usaha tercatat sebesar ${rupiah(data.totalAset)}, yang terdiri dari kas sebesar ${rupiah(data.kas)}, bank sebesar ${rupiah(data.bank)}, dan piutang usaha sebesar ${rupiah(data.piutang)}. Sementara itu, total liabilitas usaha tercatat sebesar ${rupiah(data.liabilitas)}, dan total ekuitas tercatat sebesar ${rupiah(data.totalEkuitas)}. Jumlah liabilitas dan ekuitas sebesar ${rupiah(totalLiabilitasEkuitas)} dibandingkan dengan total aset sebesar ${rupiah(data.totalAset)}. $balanceText";
  }

  Widget bulletText(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, size: 6, color: AppColors.textDark),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: paragraphStyle())),
        ],
      ),
    );
  }

  List<InlineSpan> posisiKeuanganOpening(LaporanData data, String periode) {
    return [
      normalSpan("Pada periode $periode, "),
      boldSpan("total aset usaha tercatat sebesar ${rupiah(data.totalAset)}"),
      normalSpan(" dengan rincian sebagai berikut:"),
    ];
  }

  List<String> posisiKeuanganPoints(
    LaporanData data,
    num totalLiabilitasEkuitas,
    num selisihNeraca,
  ) {
    return [
      "Aset terdiri dari kas sebesar ${rupiah(data.kas)}, bank sebesar ${rupiah(data.bank)}, dan piutang usaha sebesar ${rupiah(data.piutang)}.",
      "Total liabilitas tercatat sebesar ${rupiah(data.liabilitas)}, yang terdiri dari utang usaha sebesar ${rupiah(data.utangUsaha)} dan utang pajak UMKM sebesar ${rupiah(data.utangPajak)}.",
      "Total ekuitas tercatat sebesar ${rupiah(data.totalEkuitas)}, yang terdiri dari modal sebesar ${rupiah(data.modal)} dan laba ditahan sebesar ${rupiah(data.labaDitahan)}.",
      "Jumlah liabilitas dan ekuitas sebesar ${rupiah(totalLiabilitasEkuitas)} dibandingkan dengan total aset sebesar ${rupiah(data.totalAset)}.",
    ];
  }

  List<InlineSpan> posisiKeuanganClosing(num selisihNeraca) {
    if (selisihNeraca.abs() < 1) {
      return [
        normalSpan("Berdasarkan informasi tersebut, "),
        boldSpan("selisih neraca sebesar Rp 0"),
        normalSpan(
          " menunjukkan bahwa laporan posisi keuangan berada dalam kondisi seimbang.",
        ),
      ];
    }

    return [
      normalSpan("Berdasarkan informasi tersebut, "),
      boldSpan("selisih neraca sebesar ${rupiah(selisihNeraca)}"),
      normalSpan(
        " menunjukkan adanya perbedaan antara total aset dan total liabilitas ditambah ekuitas, sehingga data transaksi atau pemetaan akun perlu diperiksa kembali.",
      ),
    ];
  }

  Widget calkAmountRow(String title, num value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE8ECF2))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontWeight: FontWeight.w700,
                fontSize: 12.3,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            rupiah(value),
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor(value),
              fontWeight: FontWeight.w900,
              fontSize: 12.3,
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
        "Data laporan belum tersedia.",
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
                  "Terjadi kesalahan saat mengambil detail laporan.\n$error",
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

class _DetailLaporanBundle {
  final LaporanData data;
  final String namaUsaha;
  final String namaUser;

  _DetailLaporanBundle({
    required this.data,
    required this.namaUsaha,
    required this.namaUser,
  });
}
