import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class StrukService {
  // =========================
  // PRINT INVOICE
  // =========================
  static Future<void> printInvoice({
    required String noInv,
    required String namaToko,
    required String alamat,
    required String noHP,
    required String metode,
    required int total,
    required int bayar,
    required int kembali,
    required List<Map<String, dynamic>> items,
  }) async {
    final Uint8List bytes = await buildInvoicePdf(
      noInv: noInv,
      namaToko: namaToko,
      alamat: alamat,
      noHP: noHP,
      metode: metode,
      total: total,
      bayar: bayar,
      kembali: kembali,
      items: items,
    );

    await Printing.layoutPdf(
      name: "Invoice $noInv",
      onLayout: (_) async => bytes,
    );
  }

  // =========================
  // BAGIKAN INVOICE
  // =========================
  static Future<void> shareInvoice({
    required String noInv,
    required String namaToko,
    required String alamat,
    required String noHP,
    required String metode,
    required int total,
    required int bayar,
    required int kembali,
    required List<Map<String, dynamic>> items,
  }) async {
    final Uint8List bytes = await buildInvoicePdf(
      noInv: noInv,
      namaToko: namaToko,
      alamat: alamat,
      noHP: noHP,
      metode: metode,
      total: total,
      bayar: bayar,
      kembali: kembali,
      items: items,
    );

    final safeNoInv = noInv.replaceAll("/", "-").replaceAll(":", "-");

    await Printing.sharePdf(bytes: bytes, filename: "INV_$safeNoInv.pdf");
  }

  // =========================
  // SIMPAN PDF
  // =========================
  static Future<File> saveInvoice({
    required String noInv,
    required String namaToko,
    required String alamat,
    required String noHP,
    required String metode,
    required int total,
    required int bayar,
    required int kembali,
    required List<Map<String, dynamic>> items,
  }) async {
    final Uint8List bytes = await buildInvoicePdf(
      noInv: noInv,
      namaToko: namaToko,
      alamat: alamat,
      noHP: noHP,
      metode: metode,
      total: total,
      bayar: bayar,
      kembali: kembali,
      items: items,
    );

    final safeNoInv = noInv.replaceAll("/", "-").replaceAll(":", "-");

    Directory directory;

    final downloadDir = Directory('/storage/emulated/0/Download');

    if (await downloadDir.exists()) {
      directory = downloadDir;
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    final file = File("${directory.path}/INV_$safeNoInv.pdf");

    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  // =========================
  // BUKA FILE PDF
  // =========================
  static Future<void> openInvoiceFile(File file) async {
    await OpenFilex.open(file.path);
  }

  // =========================
  // BUILD PDF INVOICE
  // =========================
  static Future<Uint8List> buildInvoicePdf({
    required String noInv,
    required String namaToko,
    required String alamat,
    required String noHP,
    required String metode,
    required int total,
    required int bayar,
    required int kembali,
    required List<Map<String, dynamic>> items,
  }) async {
    final pdf = pw.Document();

    String formatRupiah(num value) {
      return value.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => ".",
      );
    }

    String formatTanggal(DateTime date) {
      final tanggal = date.day.toString().padLeft(2, '0');
      final bulan = date.month.toString().padLeft(2, '0');
      final tahun = date.year.toString();
      final jam = date.hour.toString().padLeft(2, '0');
      final menit = date.minute.toString().padLeft(2, '0');

      return "$tanggal/$bulan/$tahun $jam:$menit";
    }

    final now = DateTime.now();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.fromLTRB(14, 14, 14, 14),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      namaToko,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      alamat,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                    pw.Text(
                      noHP.startsWith("Telp") ? noHP : "Telp. $noHP",
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 8),
              pw.Divider(),

              pw.Text(
                "No Invoice : $noInv",
                style: const pw.TextStyle(fontSize: 8.5),
              ),
              pw.Text(
                "Tanggal    : ${formatTanggal(now)}",
                style: const pw.TextStyle(fontSize: 8.5),
              ),
              pw.Text(
                "Metode     : $metode",
                style: const pw.TextStyle(fontSize: 8.5),
              ),

              pw.Divider(),

              ...items.map((item) {
                final nama = (item['nama'] ?? '-').toString();
                final qty = item['qty'] ?? 0;
                final harga = item['harga'] ?? 0;
                final subtotal = item['subtotal'] ?? 0;

                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 6),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        nama,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            "$qty x Rp ${formatRupiah(harga)}",
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                          pw.Text(
                            "Rp ${formatRupiah(subtotal)}",
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),

              pw.Divider(),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    "Total",
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                  pw.Text(
                    "Rp ${formatRupiah(total)}",
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 4),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Bayar", style: const pw.TextStyle(fontSize: 8.5)),
                  pw.Text(
                    "Rp ${formatRupiah(bayar)}",
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ],
              ),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Kembali", style: const pw.TextStyle(fontSize: 8.5)),
                  pw.Text(
                    "Rp ${formatRupiah(kembali)}",
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ],
              ),

              pw.Divider(),

              pw.SizedBox(height: 8),

              pw.Center(
                child: pw.Text(
                  "Terima kasih",
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),

              pw.SizedBox(height: 2),

              pw.Center(
                child: pw.Text(
                  "Selamat menikmati",
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }
}
