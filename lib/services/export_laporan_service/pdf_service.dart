// ignore_for_file: unused_local_variable, library_private_types_in_public_api, unused_element_parameter, deprecated_member_use

import 'dart:io';

import 'package:aplikasi_akuntansi_angkringan/services/export_laporan_service/laporan_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class PdfService {
  static const String appName = "AngkringanKu";

  static final PdfColor dark = PdfColor.fromHex("#111827");
  static final PdfColor grey = PdfColor.fromHex("#6B7280");
  static final PdfColor lightGrey = PdfColor.fromHex("#E5E7EB");
  static final PdfColor softGrey = PdfColor.fromHex("#F8FAFC");

  static String rupiah(num value) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  static String compactDate(DateTime date) {
    return DateFormat('dd MMMM yyyy', 'id_ID').format(date);
  }

  static String monthLabel(DateTime date) {
    return DateFormat('MMMM yyyy', 'id_ID').format(date);
  }

  static double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  static String sanitizeFileName(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s_-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
  }

  static String buildFileName({
    required String periode,
    required String namaUsaha,
  }) {
    final cleanPeriode = sanitizeFileName(periode);
    final cleanUsaha = sanitizeFileName(namaUsaha).isEmpty
        ? "usaha"
        : sanitizeFileName(namaUsaha);

    return "laporan_sakemkm_${cleanPeriode}_$cleanUsaha.pdf";
  }

  static Future<Map<String, String>> getUsahaInfo() async {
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

  static bool detectYearlyFromData(LaporanData data, DateTime start) {
    if (start.month != 1) return false;

    for (final trx in data.transaksi) {
      try {
        final date = trx['createdAt']?.toDate();

        if (date != null && date.year == start.year && date.month > 1) {
          return true;
        }
      } catch (_) {
        continue;
      }
    }

    return false;
  }

  static Future<File> generatePdf(
    LaporanData data,
    DateTime periodeStart, {
    bool? isTahunan,
    String? namaUsahaOverride,
    String? namaUserOverride,
  }) async {
    final usahaInfo = await getUsahaInfo();

    final namaUsahaRaw =
        namaUsahaOverride ?? usahaInfo["namaUsaha"] ?? "Usaha Anda";
    final namaUserRaw = namaUserOverride ?? usahaInfo["namaUser"] ?? "-";

    final namaUsaha = namaUsahaRaw.trim().isEmpty
        ? "Usaha Anda"
        : namaUsahaRaw.trim();

    final namaUser = namaUserRaw.trim().isEmpty ? "-" : namaUserRaw.trim();

    final yearly = isTahunan ?? detectYearlyFromData(data, periodeStart);

    final periodeLabel = yearly
        ? "Tahun ${periodeStart.year}"
        : monthLabel(periodeStart);

    final laporanPeriodeText = yearly
        ? "Tahun ${periodeStart.year}"
        : "Periode $periodeLabel";

    final pdf = pw.Document(
      title: "Laporan Keuangan $namaUsaha",
      author: appName,
      creator: appName,
      subject: "Laporan SAK EMKM $periodeLabel",
    );

    final theme = pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
      italic: pw.Font.helveticaOblique(),
      boldItalic: pw.Font.helveticaBoldOblique(),
    );

    // 1. COVER
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme(theme),
        footer: (context) => pageFooter(context),
        build: (context) => [
          coverPage(
            namaUsaha: namaUsaha,
            namaUser: namaUser,
            periodeLabel: periodeLabel,
            yearly: yearly,
          ),
        ],
      ),
    );

    // 2. LAPORAN LABA RUGI
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme(theme),
        footer: (context) => pageFooter(context),
        build: (context) => [
          laporanLabaRugi(data: data, periodeText: laporanPeriodeText),
        ],
      ),
    );

    // 3. LAPORAN POSISI KEUANGAN
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme(theme),
        footer: (context) => pageFooter(context),
        build: (context) => [
          laporanPosisiKeuangan(data: data, periodeText: laporanPeriodeText),
        ],
      ),
    );

    // 4. CaLK BAGIAN 1 - 4
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme(theme),
        footer: (context) => pageFooter(context),
        build: (context) => [
          catatanAtasLaporanKeuangan(
            data: data,
            namaUsaha: namaUsaha,
            periodeLabel: periodeLabel,
            yearly: yearly,
          ),
        ],
      ),
    );

    // 5. CaLK BAGIAN 5, DIPISAH HALAMAN SENDIRI
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme(theme),
        footer: (context) => pageFooter(context),
        build: (context) => [
          analisisCatatanAtasLaporan(data: data, periodeLabel: periodeLabel),
        ],
      ),
    );

    // 6. LAMPIRAN REKAP BULANAN KHUSUS TAHUNAN
    if (yearly) {
      pdf.addPage(
        pw.MultiPage(
          pageTheme: pageTheme(theme),
          footer: (context) => pageFooter(context),
          build: (context) => [
            lampiranRekapBulanan(data: data, tahun: periodeStart.year),
          ],
        ),
      );
    }

    final dir = await getApplicationDocumentsDirectory();

    final fileName = buildFileName(
      periode: yearly ? periodeStart.year.toString() : monthLabel(periodeStart),
      namaUsaha: namaUsaha,
    );

    final file = File("${dir.path}/$fileName");
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  static pw.PageTheme pageTheme(pw.ThemeData theme) {
    return pw.PageTheme(
      theme: theme,
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(56, 52, 56, 44),
    );
  }

  static pw.Widget pageFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: lightGrey, width: 0.7)),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              "Laporan dihasilkan otomatis dari aplikasi $appName",
              style: pw.TextStyle(fontSize: 8.5, color: grey),
            ),
          ),
          pw.Text(
            "Halaman ${context.pageNumber} dari ${context.pagesCount}",
            style: pw.TextStyle(fontSize: 8.5, color: grey),
          ),
        ],
      ),
    );
  }

  static pw.Widget coverPage({
    required String namaUsaha,
    required String namaUser,
    required String periodeLabel,
    required bool yearly,
  }) {
    return pw.Container(
      width: double.infinity,
      height: 650,
      padding: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 34),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: dark, width: 1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  "LAPORAN KEUANGAN",
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: dark,
                    letterSpacing: 0.5,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  yearly ? periodeLabel : "Periode $periodeLabel",
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: dark,
                  ),
                ),
              ],
            ),
          ),
          pw.Spacer(flex: 2),
          pw.Center(
            child: pw.SizedBox(
              width: 390,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  coverInfoRow("Nama Usaha", namaUsaha),
                  coverInfoRow("Pemilik/Akun", namaUser),
                  coverInfoRow("Mata Uang", "Rupiah"),
                  coverInfoRow("Tanggal Export", compactDate(DateTime.now())),
                  coverInfoRow(
                    "Sumber Data",
                    "Laporan ini disusun berdasarkan data transaksi yang tersedia pada aplikasi dan disajikan dengan mengacu pada struktur dasar laporan keuangan SAK EMKM.",
                  ),
                ],
              ),
            ),
          ),
          pw.Spacer(flex: 3),
          pw.Center(
            child: pw.Text(
              "Dihasilkan otomatis dari aplikasi $appName",
              style: pw.TextStyle(
                fontSize: 9.5,
                color: grey,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget coverInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 9),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 105,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
                color: dark,
              ),
            ),
          ),
          pw.Text(
            ": ",
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: dark,
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(fontSize: 10.5, color: dark, lineSpacing: 3),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget centeredReportTitle({
    required String title,
    required String periodeText,
  }) {
    return pw.Column(
      children: [
        pw.SizedBox(height: 22),
        pw.Center(
          child: pw.Text(
            title.toUpperCase(),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
              color: dark,
              letterSpacing: 0.4,
            ),
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Center(
          child: pw.Text(
            periodeText,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: dark,
            ),
          ),
        ),
        pw.SizedBox(height: 24),
      ],
    );
  }

  static pw.Widget laporanLabaRugi({
    required LaporanData data,
    required String periodeText,
  }) {
    final totalBeban = data.hpp + data.totalBebanUsaha;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        centeredReportTitle(
          title: "Laporan Laba Rugi",
          periodeText: periodeText,
        ),
        reportTable(
          rows: [
            tableSectionRow("PENDAPATAN"),
            tableValueRow("Pendapatan Usaha", data.pendapatan),
            tableTotalRow("JUMLAH PENDAPATAN", data.pendapatan),
            tableSpacerRow(),
            tableSectionRow("BEBAN"),
            tableValueRow("Beban Bahan Baku / HPP", data.hpp),
            if (data.bebanOperasional.isEmpty)
              tableValueRow("Beban Operasional", 0)
            else
              ...data.bebanOperasional.entries.map(
                (e) => tableValueRow("Beban ${e.key}", e.value),
              ),
            tableValueRow("Beban Sewa", data.bebanSewa),
            tableTotalRow("JUMLAH BEBAN", totalBeban),
            tableSpacerRow(),
            tableTotalRow("LABA/RUGI SEBELUM PAJAK", data.labaBersih),
            tableValueRow("Beban Pajak UMKM", data.pajak),
            tableTotalRow("LABA/RUGI SETELAH PAJAK", data.labaSetelahPajak),
          ],
        ),
        pw.SizedBox(height: 18),
        noteText(
          "Laporan laba rugi menunjukkan kinerja usaha selama periode berjalan melalui pendapatan, beban, dan laba setelah pajak.",
        ),
      ],
    );
  }

  static pw.Widget laporanPosisiKeuangan({
    required LaporanData data,
    required String periodeText,
  }) {
    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisih = data.totalAset - totalLiabilitasEkuitas;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        centeredReportTitle(
          title: "Laporan Posisi Keuangan",
          periodeText: periodeText,
        ),
        reportTable(
          rows: [
            tableSectionRow("ASET"),
            tableValueRow("Kas", data.kas),
            tableValueRow("Bank", data.bank),
            tableValueRow("Piutang Usaha", data.piutang),
            tableTotalRow("JUMLAH ASET", data.totalAset),
            tableSpacerRow(),
            tableSectionRow("LIABILITAS"),
            tableValueRow("Utang Usaha", data.utangUsaha),
            tableValueRow("Utang Pajak UMKM", data.utangPajak),
            tableTotalRow("JUMLAH LIABILITAS", data.liabilitas),
            tableSpacerRow(),
            tableSectionRow("EKUITAS"),
            tableValueRow("Modal", data.modal),
            tableValueRow("Laba Ditahan", data.labaDitahan),
            tableTotalRow("JUMLAH EKUITAS", data.totalEkuitas),
            tableSpacerRow(),
            tableTotalRow(
              "JUMLAH LIABILITAS DAN EKUITAS",
              totalLiabilitasEkuitas,
            ),
            tableTotalRow("SELISIH NERACA", selisih),
          ],
        ),
        pw.SizedBox(height: 18),
        noteText(
          "Laporan posisi keuangan menunjukkan kondisi aset, liabilitas, dan ekuitas usaha pada akhir periode laporan. Selisih neraca digunakan untuk memastikan bahwa total aset telah seimbang dengan total liabilitas dan ekuitas.",
        ),
      ],
    );
  }

  static pw.Widget reportTable({required List<pw.TableRow> rows}) {
    return pw.Table(
      border: pw.TableBorder.all(color: dark, width: 0.45),
      columnWidths: {
        0: const pw.FlexColumnWidth(2.4),
        1: const pw.FlexColumnWidth(1.1),
      },
      children: rows,
    );
  }

  static pw.TableRow tableSectionRow(String title) {
    return pw.TableRow(
      decoration: pw.BoxDecoration(color: PdfColor.fromHex("#F3F4F6")),
      children: [
        tableCell(
          title,
          bold: true,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        ),
        tableCell(
          "",
          bold: true,
          alignRight: true,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        ),
      ],
    );
  }

  static pw.TableRow tableValueRow(String label, num value) {
    return pw.TableRow(
      children: [
        tableCell(
          label,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
        tableCell(
          rupiah(value),
          alignRight: true,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
      ],
    );
  }

  static pw.TableRow tableTotalRow(String label, num value) {
    return pw.TableRow(
      decoration: pw.BoxDecoration(color: PdfColor.fromHex("#FAFAFA")),
      children: [
        tableCell(
          label,
          bold: true,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        ),
        tableCell(
          rupiah(value),
          bold: true,
          alignRight: true,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        ),
      ],
    );
  }

  static pw.TableRow tableSpacerRow() {
    return pw.TableRow(
      children: [
        pw.Container(height: 8, color: PdfColor.fromHex("#FFFFFF")),
        pw.Container(height: 8, color: PdfColor.fromHex("#FFFFFF")),
      ],
    );
  }

  static pw.Widget tableCell(
    String text, {
    bool bold = false,
    bool alignRight = false,
    pw.EdgeInsets padding = const pw.EdgeInsets.symmetric(
      horizontal: 8,
      vertical: 6,
    ),
  }) {
    return pw.Container(
      padding: padding,
      alignment: alignRight
          ? pw.Alignment.centerRight
          : pw.Alignment.centerLeft,
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 10,
          color: dark,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget noteText(String text) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: softGrey,
        border: pw.Border.all(color: lightGrey, width: 0.7),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 9.5, color: grey, lineSpacing: 3),
      ),
    );
  }

  static pw.Widget catatanAtasLaporanKeuangan({
    required LaporanData data,
    required String namaUsaha,
    required String periodeLabel,
    required bool yearly,
  }) {
    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisihNeraca = data.totalAset - totalLiabilitasEkuitas;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        centeredReportTitle(
          title: "Catatan Atas Laporan Keuangan",
          periodeText: yearly ? periodeLabel : "Periode $periodeLabel",
        ),

        calkMainTitle("1. UMUM"),
        calkParagraph(
          "Laporan keuangan ini disusun untuk $namaUsaha ${yearly ? "untuk $periodeLabel" : "pada periode $periodeLabel"}. Informasi laporan bersumber dari transaksi usaha yang dicatat melalui aplikasi, baik transaksi kasir maupun transaksi manual.",
        ),

        calkMainTitle("2. DASAR PENYUSUNAN"),
        calkParagraph(
          "Laporan ini disusun dengan mengacu pada struktur dasar SAK EMKM, yaitu laporan posisi keuangan, laporan laba rugi, dan catatan atas laporan keuangan. Penyajian laporan menggunakan mata uang Rupiah.",
        ),

        calkMainTitle("3. IKHTISAR KEBIJAKAN PENCATATAN"),
        calkNumberedText(
          number: "1",
          title: "Pendapatan Usaha",
          text:
              "Pendapatan usaha dicatat berdasarkan transaksi penjualan dari mode kasir dan pencatatan manual yang tersimpan pada aplikasi.",
        ),
        calkNumberedText(
          number: "2",
          title: "Beban Usaha",
          text:
              "Beban usaha dicatat berdasarkan transaksi pengeluaran yang diinput pengguna, seperti beban bahan baku, beban operasional, dan beban sewa.",
        ),
        calkNumberedText(
          number: "3",
          title: "Kas dan Bank",
          text:
              "Kas dan bank disajikan berdasarkan akun atau sumber dana yang dipilih pengguna pada saat transaksi dicatat.",
        ),
        calkNumberedText(
          number: "4",
          title: "Piutang dan Utang Usaha",
          text:
              "Piutang usaha dicatat ketika terdapat hak usaha yang belum diterima pembayarannya. Utang usaha dicatat ketika terdapat kewajiban usaha kepada supplier atau pihak lain yang belum dilunasi.",
        ),
        calkNumberedText(
          number: "5",
          title: "Pajak UMKM",
          text:
              "Pajak UMKM pada laporan ini disajikan sebagai simulasi PPh Final UMKM sebesar 0,5% dari pendapatan bruto pada periode laporan, dengan mengacu pada ketentuan PP Nomor 55 Tahun 2022.",
        ),
        calkNumberedText(
          number: "6",
          title: "Selisih Neraca",
          text:
              "Selisih neraca digunakan sebagai indikator pengecekan keseimbangan laporan posisi keuangan. Nilai selisih idealnya Rp0 karena dalam persamaan dasar akuntansi, total aset harus sama dengan total liabilitas ditambah ekuitas.",
        ),

        calkMainTitle("4. PENJELASAN POS LAPORAN KEUANGAN"),
        calkAmountText("1", "Pendapatan Usaha", data.pendapatan),
        calkAmountText("2", "Beban Bahan Baku / HPP", data.hpp),
        calkAmountText("3", "Beban Operasional", data.totalBebanUsaha),
        calkAmountText("4", "Beban Sewa", data.bebanSewa),
        calkAmountText("5", "Kas dan Bank", data.kas + data.bank),
        calkAmountText("6", "Piutang Usaha", data.piutang),
        calkAmountText("7", "Utang Usaha", data.utangUsaha),
        calkAmountText("8", "Utang Pajak UMKM", data.utangPajak),
        calkAmountText("9", "Modal", data.modal),
        calkAmountText("10", "Laba Ditahan", data.labaDitahan),
        calkAmountText("11", "Ekuitas", data.totalEkuitas),
      ],
    );
  }

  static pw.Widget analisisCatatanAtasLaporan({
    required LaporanData data,
    required String periodeLabel,
  }) {
    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisihNeraca = data.totalAset - totalLiabilitasEkuitas;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        calkMainTitle("5. ANALISIS DAN PENJELASAN LAPORAN KEUANGAN", top: 0),

        calkSubTitle("1. Laporan Laba Rugi"),
        calkParagraph(labaRugiOpeningText(data, periodeLabel), left: 24),
        ...labaRugiPointTexts(data).map((item) => calkDashText(item, left: 24)),
        calkParagraph(labaRugiClosingText(data, periodeLabel), left: 24),

        calkSubTitle("2. Laporan Posisi Keuangan"),
        calkParagraph(posisiKeuanganOpeningText(data, periodeLabel), left: 24),
        ...posisiKeuanganPointTexts(
          data,
          totalLiabilitasEkuitas,
        ).map((item) => calkDashText(item, left: 24)),
        calkParagraph(posisiKeuanganClosingText(selisihNeraca), left: 24),

        calkSubTitle("3. Asumsi dan Kebijakan Akuntansi"),
        calkParagraph(
          "Laporan ini disusun berdasarkan data transaksi yang tercatat pada aplikasi.",
          left: 24,
        ),
        calkParagraph(
          "Penyusunan laporan mengikuti kebijakan pencatatan yang diterapkan oleh pelaku usaha dan disajikan melalui pendekatan struktur dasar SAK EMKM.",
          left: 24,
        ),

        pw.SizedBox(height: 10),
        noteText(
          "Catatan atas laporan keuangan ini dihasilkan otomatis berdasarkan data transaksi yang tersedia pada aplikasi.",
        ),
      ],
    );
  }

  static pw.Widget calkMainTitle(String title, {double top = 12}) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: top, bottom: 6),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: dark,
        ),
      ),
    );
  }

  static pw.Widget calkSubTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 8, bottom: 5, left: 18),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 10.3,
          fontWeight: pw.FontWeight.bold,
          color: dark,
        ),
      ),
    );
  }

  static pw.Widget calkParagraph(String text, {double left = 0}) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: 7, left: left),
      child: pw.Text(text, style: paragraphStyle()),
    );
  }

  static pw.Widget calkNumberedText({
    required String number,
    required String title,
    required String text,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6, left: 18),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 24,
            child: pw.Text(
              "$number.",
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: dark,
                lineSpacing: 3,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.RichText(
              text: pw.TextSpan(
                style: paragraphStyle(),
                children: [
                  pw.TextSpan(
                    text: "$title. ",
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  pw.TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget calkAmountText(String number, String title, num amount) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5, left: 18),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 28,
            child: pw.Text(
              "$number.",
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: dark,
                lineSpacing: 3,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.RichText(
              text: pw.TextSpan(
                style: paragraphStyle(),
                children: [
                  pw.TextSpan(
                    text: "$title ",
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  pw.TextSpan(text: "sebesar "),
                  pw.TextSpan(
                    text: rupiah(amount),
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  pw.TextSpan(text: "."),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget calkDashText(String text, {double left = 0}) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: 5, left: left + 10),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 12,
            child: pw.Text(
              "-",
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: dark,
                lineSpacing: 3,
              ),
            ),
          ),
          pw.Expanded(child: pw.Text(text, style: paragraphStyle())),
        ],
      ),
    );
  }

  static pw.TextStyle paragraphStyle() {
    return pw.TextStyle(fontSize: 10, color: dark, lineSpacing: 3);
  }

  static String labaRugiOpeningText(LaporanData data, String periode) {
    if (data.labaSetelahPajak > 0) {
      return "Laporan laba rugi pada periode $periode menunjukkan laba setelah pajak sebesar ${rupiah(data.labaSetelahPajak)} karena:";
    }

    if (data.labaSetelahPajak < 0) {
      return "Laporan laba rugi pada periode $periode menunjukkan rugi setelah pajak sebesar ${rupiah(data.labaSetelahPajak.abs())} karena:";
    }

    return "Laporan laba rugi pada periode $periode menunjukkan posisi impas karena:";
  }

  static List<String> labaRugiPointTexts(LaporanData data) {
    final totalBeban = data.hpp + data.totalBebanUsaha;

    return [
      "Pendapatan usaha tercatat sebesar ${rupiah(data.pendapatan)}.",
      "Total beban tercatat sebesar ${rupiah(totalBeban)}, yang terdiri dari beban bahan baku/HPP sebesar ${rupiah(data.hpp)}, beban operasional sebesar ${rupiah(data.totalBebanUsaha)}, dan beban sewa sebesar ${rupiah(data.bebanSewa)}.",
      if (data.labaSetelahPajak > 0)
        "Pendapatan usaha lebih tinggi dibandingkan total beban, sehingga usaha memperoleh laba pada periode ini."
      else if (data.labaSetelahPajak < 0)
        "Total beban lebih tinggi dibandingkan pendapatan usaha, sehingga usaha mengalami kerugian pada periode ini."
      else
        "Pendapatan usaha dan total beban berada pada posisi yang seimbang.",
    ];
  }

  static String labaRugiClosingText(LaporanData data, String periode) {
    if (data.labaSetelahPajak > 0) {
      return "Berdasarkan data tersebut, usaha memperoleh laba karena pendapatan yang dihasilkan lebih besar daripada biaya yang dikeluarkan selama periode $periode.";
    }

    if (data.labaSetelahPajak < 0) {
      return "Berdasarkan data tersebut, usaha mengalami kerugian yang disebabkan oleh biaya yang lebih besar daripada pendapatan yang dihasilkan selama periode $periode.";
    }

    return "Berdasarkan data tersebut, usaha berada dalam kondisi impas karena pendapatan dan beban berada pada jumlah yang seimbang selama periode $periode.";
  }

  static String posisiKeuanganOpeningText(LaporanData data, String periode) {
    return "Pada periode $periode, total aset usaha tercatat sebesar ${rupiah(data.totalAset)} dengan rincian sebagai berikut:";
  }

  static List<String> posisiKeuanganPointTexts(
    LaporanData data,
    num totalLiabilitasEkuitas,
  ) {
    return [
      "Aset terdiri dari kas sebesar ${rupiah(data.kas)}, bank sebesar ${rupiah(data.bank)}, dan piutang usaha sebesar ${rupiah(data.piutang)}.",
      "Total liabilitas tercatat sebesar ${rupiah(data.liabilitas)}, yang terdiri dari utang usaha sebesar ${rupiah(data.utangUsaha)} dan utang pajak UMKM sebesar ${rupiah(data.utangPajak)}.",
      "Total ekuitas tercatat sebesar ${rupiah(data.totalEkuitas)}, yang terdiri dari modal sebesar ${rupiah(data.modal)} dan laba ditahan sebesar ${rupiah(data.labaDitahan)}.",
      "Jumlah liabilitas dan ekuitas sebesar ${rupiah(totalLiabilitasEkuitas)} dibandingkan dengan total aset sebesar ${rupiah(data.totalAset)}.",
    ];
  }

  static String posisiKeuanganClosingText(num selisihNeraca) {
    if (selisihNeraca.abs() < 1) {
      return "Berdasarkan informasi tersebut, selisih neraca sebesar Rp 0 menunjukkan bahwa laporan posisi keuangan berada dalam kondisi seimbang.";
    }

    return "Berdasarkan informasi tersebut, selisih neraca sebesar ${rupiah(selisihNeraca)} menunjukkan adanya perbedaan antara total aset dan total liabilitas ditambah ekuitas, sehingga data transaksi atau pemetaan akun perlu diperiksa kembali.";
  }

  static pw.Widget lampiranRekapBulanan({
    required LaporanData data,
    required int tahun,
  }) {
    final monthly = buildMonthlySummary(data);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        centeredReportTitle(
          title: "Lampiran Rekap Bulanan",
          periodeText: "Tahun $tahun",
        ),
        pw.Table(
          border: pw.TableBorder.all(color: dark, width: 0.45),
          columnWidths: {
            0: const pw.FlexColumnWidth(0.75),
            1: const pw.FlexColumnWidth(1.2),
            2: const pw.FlexColumnWidth(1.2),
            3: const pw.FlexColumnWidth(1.2),
            4: const pw.FlexColumnWidth(1.1),
            5: const pw.FlexColumnWidth(1.25),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColor.fromHex("#F3F4F6")),
              children: [
                smallHeaderCell("Bulan"),
                smallHeaderCell("Pendapatan"),
                smallHeaderCell("Beban"),
                smallHeaderCell("Laba/Rugi"),
                smallHeaderCell("Pajak"),
                smallHeaderCell("Setelah Pajak"),
              ],
            ),
            ...monthly.map((m) {
              return pw.TableRow(
                children: [
                  smallCell(m.month),
                  smallCell(rupiah(m.pendapatan), alignRight: true),
                  smallCell(rupiah(m.beban), alignRight: true),
                  smallCell(rupiah(m.laba), alignRight: true),
                  smallCell(rupiah(m.pajak), alignRight: true),
                  smallCell(rupiah(m.setelahPajak), alignRight: true),
                ],
              );
            }),
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColor.fromHex("#FAFAFA")),
              children: [
                smallHeaderCell("TOTAL"),
                smallHeaderCell(
                  rupiah(monthly.fold<num>(0, (s, e) => s + e.pendapatan)),
                  alignRight: true,
                ),
                smallHeaderCell(
                  rupiah(monthly.fold<num>(0, (s, e) => s + e.beban)),
                  alignRight: true,
                ),
                smallHeaderCell(
                  rupiah(monthly.fold<num>(0, (s, e) => s + e.laba)),
                  alignRight: true,
                ),
                smallHeaderCell(
                  rupiah(monthly.fold<num>(0, (s, e) => s + e.pajak)),
                  alignRight: true,
                ),
                smallHeaderCell(
                  rupiah(monthly.fold<num>(0, (s, e) => s + e.setelahPajak)),
                  alignRight: true,
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 12),
        noteText(
          "Lampiran rekap bulanan digunakan untuk melihat ringkasan pendapatan, beban, laba/rugi, pajak, dan laba setelah pajak setiap bulan dalam satu tahun.",
        ),
      ],
    );
  }

  static pw.Widget smallHeaderCell(String text, {bool alignRight = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      alignment: alignRight
          ? pw.Alignment.centerRight
          : pw.Alignment.centerLeft,
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: dark,
        ),
      ),
    );
  }

  static pw.Widget smallCell(String text, {bool alignRight = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      alignment: alignRight
          ? pw.Alignment.centerRight
          : pw.Alignment.centerLeft,
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(fontSize: 7.3, color: dark),
      ),
    );
  }

  static List<_MonthlySummary> buildMonthlySummary(LaporanData data) {
    final monthNames = [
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

    final list = List.generate(
      12,
      (i) => _MonthlySummary(month: monthNames[i]),
    );

    for (final trx in data.transaksi) {
      DateTime? date;

      try {
        date = trx['createdAt']?.toDate();
      } catch (_) {
        date = null;
      }

      if (date == null) continue;

      final index = date.month - 1;

      if (index < 0 || index > 11) continue;

      final type = (trx['type'] ?? '').toString();
      final kategori = (trx['kategori'] ?? '').toString().toLowerCase();
      final total = toDouble(trx['total']);

      if (type == "income") {
        list[index].pendapatan += total;
      } else if (type == "expense") {
        list[index].beban += total;
      } else if (kategori.contains("beban")) {
        list[index].beban += total;
      }
    }

    for (final item in list) {
      item.laba = item.pendapatan - item.beban;
      item.pajak = item.pendapatan * 0.005;
      item.setelahPajak = item.laba - item.pajak;
    }

    return list;
  }

  static Future<void> sharePdf(File file) async {
    await Share.shareXFiles([
      XFile(file.path),
    ], text: "Laporan keuangan dari $appName");
  }
}

class _MonthlySummary {
  final String month;
  double pendapatan;
  double beban;
  double laba;
  double pajak;
  double setelahPajak;

  _MonthlySummary({
    required this.month,
    this.pendapatan = 0.0,
    this.beban = 0.0,
    this.laba = 0.0,
    this.pajak = 0.0,
    this.setelahPajak = 0.0,
  });
}
