// ignore_for_file: library_private_types_in_public_api, avoid_print, unused_element_parameter, deprecated_member_use

import 'dart:io';

import 'package:aplikasi_akuntansi_angkringan/services/export_laporan_service/laporan_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExcelService {
  static const String appName = "AngkringanKu";

  // ============================================================
  // FORMAT DASAR
  // ============================================================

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
        ? 'usaha'
        : sanitizeFileName(namaUsaha);

    return 'laporan_sakemkm_${cleanPeriode}_$cleanUsaha.xlsx';
  }

  // ============================================================
  // DATA USAHA
  // ============================================================

  static Future<Map<String, String>> getUsahaInfo() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        return {'namaUsaha': 'Usaha Anda', 'namaUser': '-'};
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data() ?? {};

      return {
        'namaUsaha': (data['namaUsaha'] ?? 'Usaha Anda').toString(),
        'namaUser': (data['namaUser'] ?? '-').toString(),
      };
    } catch (_) {
      return {'namaUsaha': 'Usaha Anda', 'namaUser': '-'};
    }
  }

  static bool detectYearlyFromData(LaporanData data, DateTime start) {
    if (start.month != 1) return false;

    for (final trx in data.transaksi) {
      try {
        final rawDate = trx['createdAt'];
        final date = rawDate?.toDate();

        if (date != null && date.year == start.year && date.month > 1) {
          return true;
        }
      } catch (_) {
        continue;
      }
    }

    return false;
  }

  // ============================================================
  // GENERATE EXCEL
  // ============================================================

  static Future<File> generateExcel(
    LaporanData data,
    DateTime periodeStart, {
    bool? isTahunan,
    String? namaUsahaOverride,
    String? namaUserOverride,
  }) async {
    String tahap = 'memulai export Excel';

    try {
      tahap = 'mengambil informasi usaha';
      final usahaInfo = await getUsahaInfo();

      final namaUsahaRaw =
          namaUsahaOverride ?? usahaInfo['namaUsaha'] ?? 'Usaha Anda';
      final namaUserRaw = namaUserOverride ?? usahaInfo['namaUser'] ?? '-';

      final namaUsaha = namaUsahaRaw.trim().isEmpty
          ? 'Usaha Anda'
          : namaUsahaRaw.trim();

      final namaUser = namaUserRaw.trim().isEmpty ? '-' : namaUserRaw.trim();

      final yearly = isTahunan ?? detectYearlyFromData(data, periodeStart);

      final periodeLabel = yearly
          ? 'Tahun ${periodeStart.year}'
          : monthLabel(periodeStart);

      final periodeText = yearly
          ? 'Tahun ${periodeStart.year}'
          : 'Periode $periodeLabel';

      tahap = 'membuat workbook Excel';
      final excel = Excel.createExcel();

      // Sheet1 adalah sheet bawaan dari package Excel.
      // Sengaja dipakai langsung agar tidak perlu rename/delete.
      tahap = 'mengisi Sheet1 laporan utama';
      final laporanSheet = excel['Sheet1'];

      createLaporanUtamaSheet(
        sheet: laporanSheet,
        data: data,
        namaUsaha: namaUsaha,
        namaUser: namaUser,
        periodeText: periodeText,
      );

      tahap = 'mengisi sheet CaLK';
      final calkSheet = excel['CaLK'];

      createCalkSheet(
        sheet: calkSheet,
        data: data,
        namaUsaha: namaUsaha,
        periodeLabel: periodeLabel,
        yearly: yearly,
      );

      if (yearly) {
        tahap = 'mengisi sheet Rekap Bulanan';
        final rekapSheet = excel['Rekap Bulanan'];

        createRekapBulananSheet(
          sheet: rekapSheet,
          data: data,
          tahun: periodeStart.year,
        );
      }

      tahap = 'mengisi sheet Transaksi';
      final transaksiSheet = excel['Transaksi'];

      createTransaksiSheet(
        sheet: transaksiSheet,
        data: data,
        periodeText: periodeText,
      );

      tahap = 'menyimpan file Excel';
      final List<int>? bytes = excel.save();

      if (bytes == null || bytes.isEmpty) {
        throw Exception('Data file Excel kosong.');
      }

      tahap = 'menentukan folder penyimpanan';
      final directory = await getApplicationDocumentsDirectory();

      final fileName = buildFileName(
        periode: yearly
            ? periodeStart.year.toString()
            : monthLabel(periodeStart),
        namaUsaha: namaUsaha,
      );

      tahap = 'menulis file Excel';
      final file = File('${directory.path}/$fileName');

      await file.writeAsBytes(bytes, flush: true);

      return file;
    } catch (e, stackTrace) {
      print('========== ERROR EXPORT EXCEL ==========');
      print('TAHAP: $tahap');
      print('ERROR: $e');
      print('STACK TRACE: $stackTrace');
      print('========================================');

      throw Exception('$tahap: $e');
    }
  }

  // ============================================================
  // STYLE SEDERHANA
  // ============================================================

  static CellStyle titleStyle() {
    return CellStyle(
      bold: true,
      fontSize: 15,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle subtitleStyle() {
    return CellStyle(
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle sectionStyle() {
    return CellStyle(
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle labelStyle({bool bold = false}) {
    return CellStyle(
      bold: bold,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle valueStyle({bool bold = false}) {
    return CellStyle(
      bold: bold,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle paragraphStyle({bool bold = false}) {
    return CellStyle(
      bold: bold,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Top,
    );
  }

  // ============================================================
  // HELPER CELL
  // ============================================================

  static void setCell(
    Sheet sheet,
    int row,
    int column,
    dynamic value, {
    CellStyle? style,
  }) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(rowIndex: row, columnIndex: column),
    );

    cell.value = value;

    if (style != null) {
      cell.cellStyle = style;
    }
  }

  static void setMainWidths(Sheet sheet) {
    sheet.setColWidth(0, 40);
    sheet.setColWidth(1, 25);
    sheet.setColWidth(2, 3);
  }

  static void setCalkWidths(Sheet sheet) {
    sheet.setColWidth(0, 115);
    sheet.setColWidth(1, 3);
  }

  static void setTransaksiWidths(Sheet sheet) {
    sheet.setColWidth(0, 22);
    sheet.setColWidth(1, 18);
    sheet.setColWidth(2, 25);
    sheet.setColWidth(3, 20);
    sheet.setColWidth(4, 22);
    sheet.setColWidth(5, 40);
  }

  static int writeTitle(
    Sheet sheet,
    int row,
    String title,
    String periodeText,
  ) {
    setCell(sheet, row, 0, title, style: titleStyle());
    row++;

    setCell(sheet, row, 0, periodeText, style: subtitleStyle());
    row += 2;

    return row;
  }

  static int writeSection(Sheet sheet, int row, String title) {
    setCell(sheet, row, 0, title, style: sectionStyle());
    return row + 1;
  }

  static int writeValueRow(
    Sheet sheet,
    int row,
    String label,
    num value, {
    bool bold = false,
  }) {
    setCell(sheet, row, 0, label, style: labelStyle(bold: bold));
    setCell(sheet, row, 1, rupiah(value), style: valueStyle(bold: bold));
    return row + 1;
  }

  static int writeInfoRow(Sheet sheet, int row, String label, String value) {
    setCell(sheet, row, 0, label, style: labelStyle(bold: true));
    setCell(sheet, row, 1, value, style: labelStyle());
    return row + 1;
  }

  // ============================================================
  // SHEET1 - LAPORAN UTAMA
  // ============================================================

  static void createLaporanUtamaSheet({
    required Sheet sheet,
    required LaporanData data,
    required String namaUsaha,
    required String namaUser,
    required String periodeText,
  }) {
    setMainWidths(sheet);

    var row = 0;

    row = writeTitle(sheet, row, 'LAPORAN KEUANGAN', periodeText);

    row = writeSection(sheet, row, 'IDENTITAS LAPORAN');
    row++;

    row = writeInfoRow(sheet, row, 'Nama Usaha', namaUsaha);
    row = writeInfoRow(sheet, row, 'Pemilik/Akun', namaUser);
    row = writeInfoRow(sheet, row, 'Mata Uang', 'Rupiah');
    row = writeInfoRow(
      sheet,
      row,
      'Tanggal Export',
      compactDate(DateTime.now()),
    );

    row++;
    setCell(sheet, row, 0, 'Sumber Data', style: labelStyle(bold: true));
    row++;
    setCell(
      sheet,
      row,
      0,
      'Laporan ini disusun berdasarkan data transaksi yang tersedia pada aplikasi dan disajikan dengan mengacu pada struktur dasar laporan keuangan SAK EMKM.',
      style: paragraphStyle(),
    );

    row += 3;

    // ------------------------------------------------------------
    // LAPORAN LABA RUGI
    // ------------------------------------------------------------
    row = writeSection(sheet, row, 'LAPORAN LABA RUGI');
    row++;

    row = writeSection(sheet, row, 'PENDAPATAN');
    row = writeValueRow(sheet, row, 'Pendapatan Usaha', data.pendapatan);
    row = writeValueRow(
      sheet,
      row,
      'JUMLAH PENDAPATAN',
      data.pendapatan,
      bold: true,
    );

    row++;
    row = writeSection(sheet, row, 'BEBAN');
    row = writeValueRow(sheet, row, 'Beban Bahan Baku / HPP', data.hpp);

    if (data.bebanOperasional.isEmpty) {
      row = writeValueRow(sheet, row, 'Beban Operasional', 0);
    } else {
      for (final entry in data.bebanOperasional.entries) {
        row = writeValueRow(sheet, row, 'Beban ${entry.key}', entry.value);
      }
    }

    row = writeValueRow(
      sheet,
      row,
      'JUMLAH BEBAN',
      data.hpp + data.totalBebanUsaha,
      bold: true,
    );

    row++;
    row = writeValueRow(
      sheet,
      row,
      'LABA/RUGI SEBELUM PAJAK',
      data.labaBersih,
      bold: true,
    );

    row = writeValueRow(sheet, row, 'Beban Pajak UMKM', data.pajak);

    row = writeValueRow(
      sheet,
      row,
      'LABA/RUGI SETELAH PAJAK',
      data.labaSetelahPajak,
      bold: true,
    );

    row += 3;

    // ------------------------------------------------------------
    // LAPORAN POSISI KEUANGAN
    // ------------------------------------------------------------
    row = writeSection(sheet, row, 'LAPORAN POSISI KEUANGAN');
    row++;

    row = writeSection(sheet, row, 'ASET');
    row = writeValueRow(sheet, row, 'Kas', data.kas);
    row = writeValueRow(sheet, row, 'Bank', data.bank);
    row = writeValueRow(sheet, row, 'Piutang Usaha', data.piutang);
    row = writeValueRow(sheet, row, 'JUMLAH ASET', data.totalAset, bold: true);

    row++;
    row = writeSection(sheet, row, 'LIABILITAS');
    row = writeValueRow(sheet, row, 'Utang Usaha', data.utangUsaha);
    row = writeValueRow(sheet, row, 'Utang Pajak UMKM', data.utangPajak);
    row = writeValueRow(
      sheet,
      row,
      'JUMLAH LIABILITAS',
      data.liabilitas,
      bold: true,
    );

    row++;
    row = writeSection(sheet, row, 'EKUITAS');
    row = writeValueRow(sheet, row, 'Modal', data.modal);
    row = writeValueRow(sheet, row, 'Laba Ditahan', data.labaDitahan);
    row = writeValueRow(
      sheet,
      row,
      'JUMLAH EKUITAS',
      data.totalEkuitas,
      bold: true,
    );

    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisihNeraca = data.totalAset - totalLiabilitasEkuitas;

    row++;
    row = writeValueRow(
      sheet,
      row,
      'JUMLAH LIABILITAS DAN EKUITAS',
      totalLiabilitasEkuitas,
      bold: true,
    );

    row = writeValueRow(
      sheet,
      row,
      'SELISIH NERACA',
      selisihNeraca,
      bold: true,
    );

    row += 3;

    setCell(
      sheet,
      row,
      0,
      'Dihasilkan otomatis dari aplikasi $appName',
      style: paragraphStyle(bold: true),
    );
  }

  // ============================================================
  // SHEET CaLK
  // ============================================================

  static void createCalkSheet({
    required Sheet sheet,
    required LaporanData data,
    required String namaUsaha,
    required String periodeLabel,
    required bool yearly,
  }) {
    setCalkWidths(sheet);

    final periodeText = yearly ? periodeLabel : 'Periode $periodeLabel';

    var row = 0;

    setCell(
      sheet,
      row,
      0,
      'CATATAN ATAS LAPORAN KEUANGAN',
      style: titleStyle(),
    );
    row++;

    setCell(sheet, row, 0, periodeText, style: subtitleStyle());
    row += 2;

    row = writeCalkSection(sheet, row, '1. UMUM');
    row = writeCalkText(
      sheet,
      row,
      '   Laporan keuangan ini disusun untuk $namaUsaha ${yearly ? "untuk $periodeLabel" : "pada periode $periodeLabel"}. Informasi laporan bersumber dari transaksi usaha yang dicatat melalui aplikasi, baik transaksi kasir maupun transaksi manual.',
    );

    row = writeCalkSection(sheet, row, '2. DASAR PENYUSUNAN');
    row = writeCalkText(
      sheet,
      row,
      '   Laporan ini disusun dengan mengacu pada struktur dasar SAK EMKM, yaitu laporan posisi keuangan, laporan laba rugi, dan catatan atas laporan keuangan. Penyajian laporan menggunakan mata uang Rupiah.',
    );

    row = writeCalkSection(sheet, row, '3. IKHTISAR KEBIJAKAN PENCATATAN');
    row = writeCalkText(
      sheet,
      row,
      '   1. Pendapatan Usaha. Pendapatan usaha dicatat berdasarkan transaksi penjualan dari mode kasir dan pencatatan manual yang tersimpan pada aplikasi.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   2. Beban Usaha. Beban usaha dicatat berdasarkan transaksi pengeluaran yang diinput pengguna, seperti beban bahan baku, beban operasional, dan beban sewa.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   3. Kas dan Bank. Kas dan bank disajikan berdasarkan akun atau sumber dana yang dipilih pengguna pada saat transaksi dicatat.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   4. Piutang dan Utang Usaha. Piutang usaha dicatat ketika terdapat hak usaha yang belum diterima pembayarannya. Utang usaha dicatat ketika terdapat kewajiban usaha kepada supplier atau pihak lain yang belum dilunasi.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   5. Pajak UMKM. Pajak UMKM pada laporan ini disajikan sebagai simulasi PPh Final UMKM sebesar 0,5% dari pendapatan bruto pada periode laporan, dengan mengacu pada ketentuan PP Nomor 55 Tahun 2022.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   6. Selisih Neraca. Selisih neraca digunakan sebagai indikator pengecekan keseimbangan laporan posisi keuangan. Nilai selisih idealnya Rp0 karena total aset harus sama dengan total liabilitas ditambah ekuitas.',
    );

    row = writeCalkSection(sheet, row, '4. PENJELASAN POS LAPORAN KEUANGAN');
    row = writeCalkText(
      sheet,
      row,
      '   1. Pendapatan Usaha sebesar ${rupiah(data.pendapatan)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   2. Beban Bahan Baku / HPP sebesar ${rupiah(data.hpp)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   3. Beban Operasional sebesar ${rupiah(data.totalBebanUsaha)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   4. Beban Sewa sebesar ${rupiah(data.bebanSewa)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   5. Kas dan Bank sebesar ${rupiah(data.kas + data.bank)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   6. Piutang Usaha sebesar ${rupiah(data.piutang)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   7. Utang Usaha sebesar ${rupiah(data.utangUsaha)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   8. Utang Pajak UMKM sebesar ${rupiah(data.utangPajak)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   9. Modal sebesar ${rupiah(data.modal)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   10. Laba Ditahan sebesar ${rupiah(data.labaDitahan)}.',
    );
    row = writeCalkText(
      sheet,
      row,
      '   11. Ekuitas sebesar ${rupiah(data.totalEkuitas)}.',
    );

    final totalLiabilitasEkuitas = data.liabilitas + data.totalEkuitas;
    final selisihNeraca = data.totalAset - totalLiabilitasEkuitas;

    row = writeCalkSection(
      sheet,
      row,
      '5. ANALISIS DAN PENJELASAN LAPORAN KEUANGAN',
    );

    row = writeCalkText(sheet, row, '   1. Laporan Laba Rugi');
    row = writeCalkText(
      sheet,
      row,
      '      ${labaRugiAnalysisText(data, periodeLabel)}',
    );

    row = writeCalkText(sheet, row, '   2. Laporan Posisi Keuangan');
    row = writeCalkText(
      sheet,
      row,
      '      ${posisiKeuanganAnalysisText(data, periodeLabel, totalLiabilitasEkuitas, selisihNeraca)}',
    );

    row = writeCalkText(sheet, row, '   3. Asumsi dan Kebijakan Akuntansi');
    row = writeCalkText(
      sheet,
      row,
      '      Laporan ini disusun berdasarkan data transaksi yang tercatat pada aplikasi. Penyusunan laporan mengikuti kebijakan pencatatan yang diterapkan oleh pelaku usaha dan disajikan melalui pendekatan struktur dasar SAK EMKM.',
    );

    row += 2;
    setCell(
      sheet,
      row,
      0,
      'Catatan atas laporan keuangan ini dihasilkan otomatis berdasarkan data transaksi yang tersedia pada aplikasi.',
      style: paragraphStyle(bold: true),
    );
  }

  static int writeCalkSection(Sheet sheet, int row, String text) {
    row++;
    setCell(sheet, row, 0, text, style: sectionStyle());
    return row + 1;
  }

  static int writeCalkText(Sheet sheet, int row, String text) {
    setCell(sheet, row, 0, text, style: paragraphStyle());
    return row + 1;
  }

  // ============================================================
  // NARASI CaLK
  // ============================================================

  static String labaRugiAnalysisText(LaporanData data, String periode) {
    final totalBeban = data.hpp + data.totalBebanUsaha;

    if (data.labaSetelahPajak > 0) {
      return 'Laporan laba rugi pada periode $periode menunjukkan laba setelah pajak sebesar ${rupiah(data.labaSetelahPajak)}. Kondisi tersebut terjadi karena pendapatan usaha sebesar ${rupiah(data.pendapatan)} lebih besar dibandingkan total beban sebesar ${rupiah(totalBeban)}. Berdasarkan informasi tersebut, usaha memperoleh laba karena pendapatan mampu menutup biaya yang dikeluarkan selama periode laporan.';
    }

    if (data.labaSetelahPajak < 0) {
      return 'Laporan laba rugi pada periode $periode menunjukkan rugi setelah pajak sebesar ${rupiah(data.labaSetelahPajak.abs())}. Kondisi tersebut terjadi karena total beban sebesar ${rupiah(totalBeban)} lebih besar dibandingkan pendapatan usaha sebesar ${rupiah(data.pendapatan)}. Berdasarkan informasi tersebut, usaha mengalami kerugian karena biaya yang dikeluarkan lebih besar daripada pendapatan yang dihasilkan selama periode laporan.';
    }

    return 'Laporan laba rugi pada periode $periode menunjukkan posisi impas karena pendapatan usaha sebesar ${rupiah(data.pendapatan)} berada pada jumlah yang seimbang dengan total beban sebesar ${rupiah(totalBeban)}.';
  }

  static String posisiKeuanganAnalysisText(
    LaporanData data,
    String periode,
    num totalLiabilitasEkuitas,
    num selisihNeraca,
  ) {
    final balanceText = selisihNeraca.abs() < 1
        ? 'Selisih neraca sebesar Rp 0 menunjukkan bahwa laporan posisi keuangan berada dalam kondisi seimbang.'
        : 'Selisih neraca sebesar ${rupiah(selisihNeraca)} menunjukkan adanya perbedaan antara total aset dan total liabilitas ditambah ekuitas, sehingga data transaksi atau pemetaan akun perlu diperiksa kembali.';

    return 'Pada periode $periode, total aset usaha tercatat sebesar ${rupiah(data.totalAset)}, sedangkan total liabilitas dan ekuitas tercatat sebesar ${rupiah(totalLiabilitasEkuitas)}. $balanceText';
  }

  // ============================================================
  // SHEET TRANSAKSI
  // ============================================================

  static void createTransaksiSheet({
    required Sheet sheet,
    required LaporanData data,
    required String periodeText,
  }) {
    setTransaksiWidths(sheet);

    var row = 0;

    setCell(sheet, row, 0, 'DATA TRANSAKSI', style: titleStyle());
    row++;

    setCell(sheet, row, 0, periodeText, style: subtitleStyle());
    row += 2;

    final headers = [
      'Tanggal',
      'Jenis',
      'Kategori',
      'Akun',
      'Nominal',
      'Keterangan',
    ];

    for (var column = 0; column < headers.length; column++) {
      setCell(sheet, row, column, headers[column], style: sectionStyle());
    }

    row++;

    if (data.transaksi.isEmpty) {
      setCell(
        sheet,
        row,
        0,
        'Belum terdapat transaksi pada periode laporan.',
        style: paragraphStyle(),
      );
      return;
    }

    for (final trx in data.transaksi) {
      DateTime? tanggal;

      try {
        final rawDate = trx['createdAt'];
        tanggal = rawDate?.toDate();
      } catch (_) {
        tanggal = null;
      }

      final jenis = (trx['type'] ?? '-').toString();
      final kategori = (trx['kategori'] ?? '-').toString();
      final akun = (trx['akun'] ?? trx['sumber'] ?? '-').toString();
      final nominal = toDouble(trx['total']);
      final keterangan = (trx['keterangan'] ?? trx['description'] ?? '-')
          .toString();

      setCell(
        sheet,
        row,
        0,
        tanggal == null ? '-' : compactDate(tanggal),
        style: labelStyle(),
      );
      setCell(sheet, row, 1, jenis, style: labelStyle());
      setCell(sheet, row, 2, kategori, style: labelStyle());
      setCell(sheet, row, 3, akun, style: labelStyle());
      setCell(sheet, row, 4, rupiah(nominal), style: valueStyle());
      setCell(sheet, row, 5, keterangan, style: labelStyle());

      row++;
    }
  }

  // ============================================================
  // SHEET REKAP BULANAN KHUSUS TAHUNAN
  // ============================================================

  static void createRekapBulananSheet({
    required Sheet sheet,
    required LaporanData data,
    required int tahun,
  }) {
    sheet.setColWidth(0, 14);
    sheet.setColWidth(1, 22);
    sheet.setColWidth(2, 22);
    sheet.setColWidth(3, 22);
    sheet.setColWidth(4, 22);
    sheet.setColWidth(5, 24);

    var row = 0;

    setCell(sheet, row, 0, 'REKAP BULANAN', style: titleStyle());
    row++;

    setCell(sheet, row, 0, 'Tahun $tahun', style: subtitleStyle());
    row += 2;

    final headers = [
      'Bulan',
      'Pendapatan',
      'Beban',
      'Laba/Rugi',
      'Pajak',
      'Setelah Pajak',
    ];

    for (var column = 0; column < headers.length; column++) {
      setCell(sheet, row, column, headers[column], style: sectionStyle());
    }

    row++;

    final monthly = buildMonthlySummary(data);

    for (final item in monthly) {
      setCell(sheet, row, 0, item.month, style: labelStyle());
      setCell(sheet, row, 1, rupiah(item.pendapatan), style: valueStyle());
      setCell(sheet, row, 2, rupiah(item.beban), style: valueStyle());
      setCell(sheet, row, 3, rupiah(item.laba), style: valueStyle());
      setCell(sheet, row, 4, rupiah(item.pajak), style: valueStyle());
      setCell(sheet, row, 5, rupiah(item.setelahPajak), style: valueStyle());
      row++;
    }

    row++;

    setCell(sheet, row, 0, 'TOTAL', style: labelStyle(bold: true));
    setCell(
      sheet,
      row,
      1,
      rupiah(monthly.fold<num>(0, (total, item) => total + item.pendapatan)),
      style: valueStyle(bold: true),
    );
    setCell(
      sheet,
      row,
      2,
      rupiah(monthly.fold<num>(0, (total, item) => total + item.beban)),
      style: valueStyle(bold: true),
    );
    setCell(
      sheet,
      row,
      3,
      rupiah(monthly.fold<num>(0, (total, item) => total + item.laba)),
      style: valueStyle(bold: true),
    );
    setCell(
      sheet,
      row,
      4,
      rupiah(monthly.fold<num>(0, (total, item) => total + item.pajak)),
      style: valueStyle(bold: true),
    );
    setCell(
      sheet,
      row,
      5,
      rupiah(monthly.fold<num>(0, (total, item) => total + item.setelahPajak)),
      style: valueStyle(bold: true),
    );
  }

  static List<_MonthlySummary> buildMonthlySummary(LaporanData data) {
    final monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    final list = List.generate(
      12,
      (index) => _MonthlySummary(month: monthNames[index]),
    );

    for (final trx in data.transaksi) {
      DateTime? date;

      try {
        final rawDate = trx['createdAt'];
        date = rawDate?.toDate();
      } catch (_) {
        date = null;
      }

      if (date == null) continue;

      final monthIndex = date.month - 1;

      if (monthIndex < 0 || monthIndex > 11) continue;

      final type = (trx['type'] ?? '').toString().toLowerCase();
      final kategori = (trx['kategori'] ?? '').toString().toLowerCase();
      final total = toDouble(trx['total']);

      if (type == 'income') {
        list[monthIndex].pendapatan += total;
      } else if (type == 'expense' || kategori.contains('beban')) {
        list[monthIndex].beban += total;
      }
    }

    for (final item in list) {
      item.laba = item.pendapatan - item.beban;
      item.pajak = item.pendapatan * 0.005;
      item.setelahPajak = item.laba - item.pajak;
    }

    return list;
  }

  // ============================================================
  // SHARE FILE
  // ============================================================

  static Future<void> shareExcel(File file) async {
    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Laporan keuangan dari $appName');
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
