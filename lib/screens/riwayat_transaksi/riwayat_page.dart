// ignore_for_file: use_build_context_synchronously, avoid_types_as_parameter_names, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/app_colors.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  DateTime selectedMonth = DateTime.now();
  String selectedType = "all";

  final TextEditingController searchController = TextEditingController();
  String searchQuery = "";

  final formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
  final onlyDateFormat = DateFormat('dd MMM yyyy', 'id_ID');

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // =========================
  // HELPER DATA
  // =========================

  String typeLabel(dynamic type) {
    if (type == 'income') return 'Pemasukan';
    if (type == 'expense') return 'Pengeluaran';
    if (type == 'modal') return 'Modal';
    if (type == 'piutang') return 'Piutang Usaha';
    if (type == 'pelunasan_piutang') return 'Pelunasan Piutang';
    if (type == 'utang') return 'Utang Usaha';
    if (type == 'pelunasan_utang') return 'Pelunasan Utang';
    return 'Transaksi';
  }

  Color typeColor(dynamic type) {
    if (type == 'income') return AppColors.success;
    if (type == 'expense') return AppColors.danger;
    if (type == 'modal') return AppColors.primaryBlue;
    if (type == 'piutang') return Colors.teal;
    if (type == 'pelunasan_piutang') return Colors.indigo;
    if (type == 'utang') return Colors.deepOrange;
    if (type == 'pelunasan_utang') return Colors.purple;
    return AppColors.textGrey;
  }

  IconData typeIcon(dynamic type) {
    if (type == 'income') return Icons.arrow_downward_rounded;
    if (type == 'expense') return Icons.arrow_upward_rounded;
    if (type == 'modal') return Icons.account_balance_wallet_rounded;
    if (type == 'piutang') return Icons.request_quote_rounded;
    if (type == 'pelunasan_piutang') return Icons.payments_rounded;
    if (type == 'utang') return Icons.assignment_late_rounded;
    if (type == 'pelunasan_utang') return Icons.account_balance_rounded;
    return Icons.receipt_long_rounded;
  }

  String signedAmount(dynamic type, double total) {
    if (type == 'expense' || type == 'pelunasan_utang') {
      return "- ${formatRupiah.format(total)}";
    }

    if (type == 'utang') {
      return formatRupiah.format(total);
    }

    return "+ ${formatRupiah.format(total)}";
  }

  double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  String cleanText(dynamic value, {String fallback = "-"}) {
    final text = (value ?? "").toString().trim();
    if (text.isEmpty || text == "null") return fallback;
    return text;
  }

  DateTime? toDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  List<Map<String, dynamic>> getItems(dynamic rawItems) {
    if (rawItems == null) return [];

    if (rawItems is List) {
      return rawItems
          .map((item) {
            if (item is Map<String, dynamic>) {
              return item;
            }

            if (item is Map) {
              return Map<String, dynamic>.from(item);
            }

            return <String, dynamic>{};
          })
          .where((item) => item.isNotEmpty)
          .toList();
    }

    return [];
  }

  bool isKasirTransaction(Map<String, dynamic> data) {
    final items = getItems(data['items']);
    final noInv = cleanText(data['no_inv'], fallback: "");
    final ket = cleanText(data['keterangan'], fallback: "").toLowerCase();

    return items.isNotEmpty || noInv.isNotEmpty || ket.contains("kasir");
  }

  String titleTransaksi(Map<String, dynamic> data) {
    if (isKasirTransaction(data)) {
      return "Invoice Kasir";
    }

    return typeLabel(data['type']);
  }

  String subtitleTransaksi(Map<String, dynamic> data) {
    final noInv = cleanText(data['no_inv'], fallback: "");
    final namaPihak = cleanText(data['namaPihak'], fallback: "");
    final kategori = cleanText(data['kategori'], fallback: "");
    final ket = cleanText(data['keterangan'], fallback: "");

    if (noInv.isNotEmpty) return noInv;
    if (namaPihak.isNotEmpty) return namaPihak;
    if (kategori.isNotEmpty) return kategori;
    if (ket.isNotEmpty) return ket;

    return "Tanpa keterangan";
  }

  bool matchSearch(Map<String, dynamic> data) {
    if (searchQuery.isEmpty) return true;

    final kategori = cleanText(data['kategori'], fallback: "").toLowerCase();
    final sub = cleanText(data['subKategori'], fallback: "").toLowerCase();
    final ket = cleanText(data['keterangan'], fallback: "").toLowerCase();
    final type = cleanText(data['type'], fallback: "").toLowerCase();
    final noInv = cleanText(data['no_inv'], fallback: "").toLowerCase();
    final namaPihak = cleanText(data['namaPihak'], fallback: "").toLowerCase();
    final status = cleanText(data['status'], fallback: "").toLowerCase();

    final items = getItems(data['items']);
    final itemText = items
        .map((item) => cleanText(item['nama'], fallback: "").toLowerCase())
        .join(" ");

    final allText =
        "$kategori $sub $ket $type $noInv $namaPihak $status $itemText";

    return allText.contains(searchQuery);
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

  BoxDecoration _cardDecoration({double radius = 24}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border.withOpacity(0.75)),
      boxShadow: _softShadow(),
    );
  }

  // =========================
  // PICK MONTH
  // =========================

  void pickMonth() {
    DateTime tempMonth = selectedMonth;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final width = MediaQuery.sizeOf(context).width;
            final crossAxisCount = width >= 420 ? 4 : 3;

            return SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),

                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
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
                                "Pilih Bulan",
                                style: TextStyle(
                                  color: AppColors.textDark,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                "Tentukan periode riwayat transaksi",
                                style: TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: _cardDecoration(radius: 22),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              setModalState(() {
                                tempMonth = DateTime(
                                  tempMonth.year - 1,
                                  tempMonth.month,
                                );
                              });
                            },
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),

                          Expanded(
                            child: Text(
                              tempMonth.year.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textDark,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),

                          IconButton(
                            onPressed: () {
                              setModalState(() {
                                tempMonth = DateTime(
                                  tempMonth.year + 1,
                                  tempMonth.month,
                                );
                              });
                            },
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    GridView.builder(
                      shrinkWrap: true,
                      itemCount: 12,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 2.35,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemBuilder: (context, index) {
                        final month = index + 1;
                        final active = tempMonth.month == month;
                        final name = DateFormat.MMM(
                          'id_ID',
                        ).format(DateTime(tempMonth.year, month));

                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            setState(() {
                              selectedMonth = DateTime(tempMonth.year, month);
                            });
                            Navigator.pop(context);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            decoration: BoxDecoration(
                              gradient: active
                                  ? AppColors.primaryGradient
                                  : null,
                              color: active ? null : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: active
                                    ? Colors.transparent
                                    : AppColors.border,
                              ),
                              boxShadow: active
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primaryBlue
                                            .withOpacity(0.20),
                                        blurRadius: 14,
                                        offset: const Offset(0, 7),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Center(
                              child: Text(
                                name,
                                style: TextStyle(
                                  color: active
                                      ? Colors.white
                                      : AppColors.textDark,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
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

  // =========================
  // DETAIL DIALOG
  // =========================

  void showDetailTransaksi({
    required String docId,
    required Map<String, dynamic> data,
  }) {
    final type = data['type'];
    final label = typeLabel(type);
    final color = typeColor(type);

    final kategori = cleanText(data['kategori']);
    final sub = cleanText(data['subKategori']);
    final ket = cleanText(data['keterangan']);
    final total = toDouble(data['total']);
    final metode = cleanText(data['metode']);
    final akun = cleanText(data['akun']);
    final sumber = cleanText(data['sumber']);
    final noInv = cleanText(data['no_inv'], fallback: "");
    final namaPihak = cleanText(data['namaPihak'], fallback: "");
    final status = cleanText(data['status'], fallback: "");
    final createdAt = toDate(data['createdAt']) ?? DateTime.now();
    final jatuhTempo = toDate(data['jatuhTempo']);
    final items = getItems(data['items']);
    final isKasir = isKasirTransaction(data);

    final bayar = toDouble(data['bayar']);
    final kembali = toDouble(data['kembali']);
    final jumlahItem = toDouble(data['jumlahItem']);
    final jumlahJenisProduk = toDouble(data['jumlahJenisProduk']);

    showDialog(
      context: context,
      builder: (context) {
        final screenHeight = MediaQuery.sizeOf(context).height;
        final screenWidth = MediaQuery.sizeOf(context).width;

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 24,
          ),
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: screenWidth >= 600 ? 430 : double.infinity,
              maxHeight: screenHeight * 0.82,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 20, 14, 18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color.withOpacity(0.95),
                          color.withOpacity(0.72),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.20),
                            ),
                          ),
                          child: Icon(
                            isKasir
                                ? Icons.receipt_long_rounded
                                : typeIcon(type),
                            color: Colors.white,
                            size: 25,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isKasir ? "Detail Invoice" : "Detail Transaksi",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isKasir ? "Transaksi kasir" : label,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.86),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isKasir) ...[
                            invoiceHeader(
                              noInv,
                              createdAt,
                              metode,
                              bayar: bayar,
                              kembali: kembali,
                            ),
                            const SizedBox(height: 14),
                          ],

                          detailSection(
                            title: "Informasi Transaksi",
                            children: [
                              if (noInv.isNotEmpty)
                                detailLine("No Invoice", noInv),
                              detailLine("Tipe", label),
                              detailLine("Kategori", kategori),
                              if (sub != "-") detailLine("Sub", sub),
                              detailLine(
                                "Tanggal",
                                dateFormat.format(createdAt),
                              ),
                              detailLine("Metode", metode),
                              detailLine("Akun", akun),
                              detailLine("Sumber", sumber),

                              if (isKasir && jumlahJenisProduk > 0)
                                detailLine(
                                  "Jenis Produk",
                                  jumlahJenisProduk.toStringAsFixed(0),
                                ),
                              if (isKasir && jumlahItem > 0)
                                detailLine(
                                  "Jumlah Item",
                                  jumlahItem.toStringAsFixed(0),
                                ),
                              if (isKasir && bayar > 0)
                                detailLine("Bayar", formatRupiah.format(bayar)),
                              if (isKasir)
                                detailLine(
                                  "Kembali",
                                  formatRupiah.format(kembali),
                                ),

                              if (namaPihak.isNotEmpty)
                                detailLine("Nama Pihak", namaPihak),
                              if (jatuhTempo != null)
                                detailLine(
                                  "Jatuh Tempo",
                                  onlyDateFormat.format(jatuhTempo),
                                ),
                              if (status.isNotEmpty)
                                detailLine("Status", status),
                              if (ket != "-") detailLine("Keterangan", ket),
                            ],
                          ),

                          if (items.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            detailSection(
                              title: "Detail Produk",
                              children: [
                                ...items.map((item) => invoiceItemLine(item)),
                              ],
                            ),
                          ],

                          const SizedBox(height: 14),

                          totalBox(total: total, color: color),
                        ],
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      border: Border(
                        top: BorderSide(
                          color: AppColors.border.withOpacity(0.8),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              showDeleteConfirmation(docId);
                            },
                            icon: const Icon(Icons.delete_outline_rounded),
                            label: const Text("Hapus"),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(color: AppColors.danger),
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Tutup"),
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
      },
    );
  }

  void showDeleteConfirmation(String docId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.danger.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_forever_rounded,
                  color: AppColors.danger,
                  size: 38,
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                "Hapus Transaksi?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Data transaksi yang dihapus tidak dapat dikembalikan.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Batal"),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);

                        try {
                          await FirebaseFirestore.instance
                              .collection('transactions')
                              .doc(docId)
                              .delete();

                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Transaksi berhasil dihapus"),
                            ),
                          );
                        } catch (_) {
                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Gagal menghapus transaksi"),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                      ),
                      child: const Text("Hapus"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget invoiceHeader(
    String noInv,
    DateTime date,
    String metode, {
    double? bayar,
    double? kembali,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryBlue.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Invoice Kasir",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 9),

          _invoiceInfoLine(
            Icons.confirmation_number_rounded,
            noInv.isEmpty ? "No invoice tidak tersedia" : noInv,
          ),

          if (bayar != null && bayar > 0)
            _invoiceInfoLine(
              Icons.payments_rounded,
              "Bayar: ${formatRupiah.format(bayar)}",
            ),

          if (kembali != null)
            _invoiceInfoLine(
              Icons.keyboard_return_rounded,
              "Kembali: ${formatRupiah.format(kembali)}",
            ),

          _invoiceInfoLine(Icons.access_time_rounded, dateFormat.format(date)),

          _invoiceInfoLine(Icons.wallet_rounded, "Metode: $metode"),
        ],
      ),
    );
  }

  Widget _invoiceInfoLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primaryBlue),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget detailSection({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 11),
          ...children,
        ],
      ),
    );
  }

  Widget invoiceItemLine(Map<String, dynamic> item) {
    final nama = cleanText(item['nama']);
    final qty = toDouble(item['qty']);
    final harga = toDouble(item['harga']);
    final subtotal = toDouble(item['subtotal']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                qty.toStringAsFixed(0),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "${qty.toStringAsFixed(0)} x ${formatRupiah.format(harga)}",
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Text(
            formatRupiah.format(subtotal),
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget totalBox({required double total, required Color color}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.16)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              "Total Transaksi",
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            formatRupiah.format(total),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              ": $value",
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // MAIN UI
  // =========================

  Widget buildChip(String label, String value, IconData icon) {
    final isActive = selectedType == value;
    final color = value == "all" ? AppColors.primaryBlue : typeColor(value);

    return Padding(
      padding: const EdgeInsets.only(right: 9),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () {
          setState(() {
            selectedType = value;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: isActive ? color : Colors.white,
            borderRadius: BorderRadius.circular(99),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : _softShadow(),
            border: Border.all(
              color: isActive ? Colors.transparent : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 15, color: isActive ? Colors.white : color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget transactionCard({
    required String docId,
    required Map<String, dynamic> data,
  }) {
    final type = data['type'];
    final color = typeColor(type);
    final icon = isKasirTransaction(data)
        ? Icons.receipt_long_rounded
        : typeIcon(type);

    final total = toDouble(data['total']);
    final date = toDate(data['createdAt']) ?? DateTime.now();

    final items = getItems(data['items']);
    final isKasir = isKasirTransaction(data);
    final title = titleTransaksi(data);
    final subtitle = subtitleTransaksi(data);

    final ket = cleanText(data['keterangan'], fallback: "");
    final kategori = cleanText(data['kategori'], fallback: "");
    final namaPihak = cleanText(data['namaPihak'], fallback: "");
    final status = cleanText(data['status'], fallback: "");

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: _cardDecoration(radius: 22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          showDetailTransaksi(docId: docId, data: data);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.11),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 22),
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
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        Text(
                          signedAmount(type, total),
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 5),

                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textGrey,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    if (isKasir && items.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          "${items.length} jenis produk • ${items.fold<double>(0, (sum, item) => sum + toDouble(item['qty'])).toStringAsFixed(0)} item",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textGrey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                    if (!isKasir && namaPihak.isNotEmpty)
                      _smallInfoText(namaPihak),

                    if (!isKasir && kategori.isNotEmpty && kategori != "-")
                      _smallInfoText(kategori),

                    if (ket.isNotEmpty && ket != "-" && !isKasir)
                      _smallInfoText(ket),

                    if (status.isNotEmpty && status != "-")
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: status == "lunas"
                                ? AppColors.success.withOpacity(0.10)
                                : AppColors.warning.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            status == "lunas" ? "Lunas" : "Belum Lunas",
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: status == "lunas"
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 9),

                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 13,
                          color: AppColors.textLight,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            dateFormat.format(date),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGrey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textLight,
                        ),
                      ],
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

  Widget _smallInfoText(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11.5,
          color: AppColors.textGrey,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: _cardDecoration(radius: 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 38,
                  color: AppColors.primaryBlue,
                ),
              ),

              const SizedBox(height: 14),

              const Text(
                "Belum Ada Transaksi",
                style: TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 7),

              const Text(
                "Transaksi pada periode ini belum tersedia. Coba pilih bulan lain atau ubah filter transaksi.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 12.8,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          bottom: BorderSide(color: AppColors.border.withOpacity(0.75)),
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Riwayat Transaksi",
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            "Pantau semua aktivitas keuangan usaha yang sudah tercatat.",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: pickMonth,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardDecoration(radius: 22),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Periode Transaksi",
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('MMMM yyyy', 'id_ID').format(selectedMonth),
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: _cardDecoration(radius: 18),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.textGrey),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: searchController,
                onChanged: (value) {
                  setState(() {
                    searchQuery = value.toLowerCase();
                  });
                },
                decoration: const InputDecoration(
                  hintText: "Cari invoice, produk, pihak, kategori...",
                  border: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                  hintStyle: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            if (searchController.text.isNotEmpty)
              InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () {
                  setState(() {
                    searchController.clear();
                    searchQuery = "";
                  });
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    color: AppColors.textGrey,
                    size: 20,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          buildChip("Semua", "all", Icons.apps_rounded),
          buildChip("Pemasukan", "income", Icons.south_west_rounded),
          buildChip("Pengeluaran", "expense", Icons.north_east_rounded),
          buildChip("Modal", "modal", Icons.wallet_rounded),
          buildChip("Piutang", "piutang", Icons.request_quote_rounded),
          buildChip(
            "Bayar Piutang",
            "pelunasan_piutang",
            Icons.payments_rounded,
          ),
          buildChip("Utang", "utang", Icons.assignment_late_rounded),
          buildChip(
            "Bayar Utang",
            "pelunasan_utang",
            Icons.account_balance_rounded,
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primaryBlue),
    );
  }

  // ignore: unused_element
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: _cardDecoration(radius: 26),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: AppColors.danger,
                size: 42,
              ),
              SizedBox(height: 12),
              Text(
                "Gagal Mengambil Data",
                style: TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 6),
              Text(
                "Terjadi kesalahan saat memuat riwayat transaksi.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 12.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Text(
            "Pengguna belum login",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    final uid = user.uid;

    final start = DateTime(selectedMonth.year, selectedMonth.month, 1);
    final end = DateTime(
      selectedMonth.year,
      selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('transactions')
                    .where('uid', isEqualTo: uid)
                    .where(
                      'createdAt',
                      isGreaterThanOrEqualTo: Timestamp.fromDate(start),
                    )
                    .where(
                      'createdAt',
                      isLessThanOrEqualTo: Timestamp.fromDate(end),
                    )
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(0, 0, 0, 116),
                      children: [
                        _buildMonthCard(),
                        _buildFilterChips(),
                        _buildSearchBar(),
                        const SizedBox(height: 70),
                        const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    );
                  }

                  if (snapshot.hasError) {
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(0, 0, 0, 116),
                      children: [
                        _buildMonthCard(),
                        _buildFilterChips(),
                        _buildSearchBar(),
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            padding: const EdgeInsets.all(22),
                            decoration: _cardDecoration(radius: 26),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.danger,
                                  size: 42,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  "Gagal Mengambil Data",
                                  style: TextStyle(
                                    color: AppColors.textDark,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  "Terjadi kesalahan saat memuat riwayat transaksi.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textGrey,
                                    fontSize: 12.5,
                                    height: 1.45,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  var docs = snapshot.data?.docs ?? [];

                  if (selectedType != "all") {
                    docs = docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return data['type'] == selectedType;
                    }).toList();
                  }

                  if (searchQuery.isNotEmpty) {
                    docs = docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return matchSearch(data);
                    }).toList();
                  }

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(0, 0, 0, 116),
                    children: [
                      _buildMonthCard(),
                      _buildFilterChips(),
                      _buildSearchBar(),

                      const SizedBox(height: 14),

                      if (docs.isEmpty)
                        emptyState()
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: docs.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;

                              return transactionCard(docId: doc.id, data: data);
                            }).toList(),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
