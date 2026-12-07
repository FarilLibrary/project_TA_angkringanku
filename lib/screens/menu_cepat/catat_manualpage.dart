// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/app_colors.dart';

class CatatManualPage extends StatefulWidget {
  const CatatManualPage({super.key});

  @override
  State<CatatManualPage> createState() => _CatatManualPageState();
}

class _CatatManualPageState extends State<CatatManualPage> {
  final TextEditingController nominalController = TextEditingController();
  final TextEditingController keteranganController = TextEditingController();
  final TextEditingController namaPihakController = TextEditingController();

  String type = "expense";
  DateTime selectedDate = DateTime.now();
  DateTime? jatuhTempo;

  String? kategori;
  String? subKategori;

  String metodeBayar = "Tunai";
  String sumberDana = "Kas Tunai";

  bool isSaving = false;

  // ── Inline error state ──────────────────────────────────────────
  final Map<String, String?> _errors = {
    'nominal': null,
    'kategori': null,
    'subKategori': null,
    'namaPihak': null,
    'jatuhTempo': null,
  };

  void _setError(String key, String? msg) {
    setState(() => _errors[key] = msg);
  }

  void _clearError(String key) {
    if (_errors[key] != null) setState(() => _errors[key] = null);
  }
  // ────────────────────────────────────────────────────────────────

  final List<String> metodeList = ["Tunai", "Transfer", "QRIS"];
  final List<String> sumberList = ["Kas Tunai", "Bank", "Piutang"];

  final format = NumberFormat.decimalPattern('id');
  final dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');

  final List<String> kategoriList = [
    "Pendapatan Usaha",
    "Modal",
    "Beban Bahan Baku",
    "Beban Operasional",
    "Beban Sewa",
    "Piutang Usaha",
    "Pelunasan Piutang",
    "Utang Usaha",
    "Pelunasan Utang",
  ];

  final List<String> subKategoriOperasional = [
    "Listrik",
    "Gaji",
    "Internet",
    "Transport",
  ];

  bool get isPiutang => kategori == "Piutang Usaha";
  bool get isPelunasanPiutang => kategori == "Pelunasan Piutang";
  bool get isUtang => kategori == "Utang Usaha";
  bool get isPelunasanUtang => kategori == "Pelunasan Utang";

  bool get butuhNamaPihak =>
      isPiutang || isPelunasanPiutang || isUtang || isPelunasanUtang;

  bool get butuhJatuhTempo => isPiutang || isUtang;

  bool get tampilPembayaran => !isPiutang && !isUtang;

  @override
  void initState() {
    super.initState();
    // Clear nominal error as soon as user types
    nominalController.addListener(() {
      if (nominalController.text.isNotEmpty) _clearError('nominal');
    });
    // Clear namaPihak error as soon as user types
    namaPihakController.addListener(() {
      if (namaPihakController.text.isNotEmpty) _clearError('namaPihak');
    });
  }

  @override
  void dispose() {
    nominalController.dispose();
    keteranganController.dispose();
    namaPihakController.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: datePickerTheme,
    );

    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> pickJatuhTempo() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: jatuhTempo ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: datePickerTheme,
    );

    if (picked != null) {
      setState(() {
        jatuhTempo = picked;
        _clearError('jatuhTempo');
      });
    }
  }

  Widget datePickerTheme(BuildContext context, Widget? child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.light(
          primary: AppColors.primaryBlue,
          onPrimary: Colors.white,
          onSurface: AppColors.textDark,
        ),
      ),
      child: child!,
    );
  }

  String getTypeByKategori(String kategoriValue) {
    final kat = kategoriValue.trim().toLowerCase();

    if (kat.contains("pendapatan usaha")) {
      return "income";
    } else if (kat.contains("modal")) {
      return "modal";
    } else if (kat.contains("piutang usaha")) {
      return "piutang";
    } else if (kat.contains("pelunasan piutang")) {
      return "pelunasan_piutang";
    } else if (kat.contains("utang usaha")) {
      return "utang";
    } else if (kat.contains("pelunasan utang")) {
      return "pelunasan_utang";
    } else {
      return "expense";
    }
  }

  String getAkun() {
    if (isPiutang) return "piutang";
    if (isUtang) return "utang";

    if (sumberDana == "Kas Tunai") {
      return "kas";
    } else if (sumberDana == "Bank") {
      return "bank";
    } else {
      return "piutang";
    }
  }

  int parseNominal(String value) {
    return int.tryParse(value.replaceAll('.', '').trim()) ?? 0;
  }

  /// Validates all fields and sets inline errors.
  /// Returns true only when everything is valid.
  bool _validate() {
    bool valid = true;

    final nominal = parseNominal(nominalController.text);
    if (nominal <= 0) {
      _setError('nominal', 'Nominal harus diisi');
      valid = false;
    } else {
      _clearError('nominal');
    }

    if (kategori == null) {
      _setError('kategori', 'Kategori transaksi harus dipilih');
      valid = false;
    } else {
      _clearError('kategori');
    }

    if (kategori == "Beban Operasional" && subKategori == null) {
      _setError('subKategori', 'Detail beban operasional harus diisi');
      valid = false;
    } else {
      _clearError('subKategori');
    }

    if (butuhNamaPihak && namaPihakController.text.trim().isEmpty) {
      _setError('namaPihak', 'Nama pihak harus diisi');
      valid = false;
    } else {
      _clearError('namaPihak');
    }

    if (butuhJatuhTempo && jatuhTempo == null) {
      _setError('jatuhTempo', 'Tanggal jatuh tempo harus dipilih');
      valid = false;
    } else {
      _clearError('jatuhTempo');
    }

    return valid;
  }

  Future<void> simpanTransaksi() async {
    if (isSaving) return;

    if (!_validate()) return; // stop & show inline errors

    setState(() => isSaving = true);

    type = getTypeByKategori(kategori!);
    final akun = getAkun();

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final nominal = parseNominal(nominalController.text);

      final Map<String, dynamic> data = {
        "uid": uid,
        "total": nominal.toDouble(),
        "type": type,
        "kategori": kategori,
        "subKategori": subKategori,
        "akun": akun,
        "sumber": tampilPembayaran ? sumberDana : akun,
        "metode": tampilPembayaran ? metodeBayar : "-",
        "keterangan": keteranganController.text.trim(),
        "createdAt": Timestamp.fromDate(selectedDate),
        "namaPihak": butuhNamaPihak ? namaPihakController.text.trim() : null,
        "jatuhTempo": jatuhTempo != null
            ? Timestamp.fromDate(jatuhTempo!)
            : null,
        "status": (isPiutang || isUtang) ? "belum_lunas" : "lunas",
      };

      await FirebaseFirestore.instance.collection('transactions').add(data);

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Transaksi gagal disimpan. Coba lagi nanti."),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  void pilihKategori(String label) {
    setState(() {
      kategori = label;
      subKategori = null;
      jatuhTempo = null;
      _clearError('kategori');
      _clearError('subKategori');
      _clearError('jatuhTempo');

      if (label == "Piutang Usaha") {
        sumberDana = "Piutang";
        metodeBayar = "Tunai";
      } else if (label == "Utang Usaha") {
        sumberDana = "Kas Tunai";
        metodeBayar = "Tunai";
      }
    });
  }

  String kategoriInfo(String? value) {
    switch (value) {
      case "Pendapatan Usaha":
        return "Hasil penjualan atau pemasukan utama dari usaha.";
      case "Modal":
        return "Uang atau aset yang dimasukkan pemilik ke dalam usaha.";
      case "Beban Bahan Baku":
        return "Biaya bahan utama untuk membuat produk jualan.";
      case "Beban Operasional":
        return "Biaya operasional seperti listrik, gaji, internet, atau transport.";
      case "Beban Sewa":
        return "Biaya sewa tempat usaha.";
      case "Piutang Usaha":
        return "Pelanggan belum membayar, sehingga dicatat sebagai piutang.";
      case "Pelunasan Piutang":
        return "Pembayaran dari pelanggan atas piutang sebelumnya.";
      case "Utang Usaha":
        return "Kewajiban usaha kepada supplier atau pihak lain.";
      case "Pelunasan Utang":
        return "Pembayaran utang usaha kepada supplier atau pihak lain.";
      default:
        return "Pilih kategori transaksi yang sesuai dengan pencatatan usaha.";
    }
  }

  Color kategoriColor(String? value) {
    if (value == "Pendapatan Usaha") return AppColors.success;
    if (value == "Modal") return AppColors.primaryBlue;
    if (value == "Piutang Usaha") return Colors.teal;
    if (value == "Pelunasan Piutang") return Colors.indigo;
    if (value == "Utang Usaha") return Colors.deepOrange;
    if (value == "Pelunasan Utang") return Colors.purple;
    return AppColors.danger;
  }

  IconData kategoriIcon(String? value) {
    if (value == "Pendapatan Usaha") return Icons.south_west_rounded;
    if (value == "Modal") return Icons.account_balance_wallet_rounded;
    if (value == "Beban Bahan Baku") return Icons.shopping_bag_rounded;
    if (value == "Beban Operasional") return Icons.settings_rounded;
    if (value == "Beban Sewa") return Icons.store_rounded;
    if (value == "Piutang Usaha") return Icons.request_quote_rounded;
    if (value == "Pelunasan Piutang") return Icons.payments_rounded;
    if (value == "Utang Usaha") return Icons.assignment_late_rounded;
    if (value == "Pelunasan Utang") return Icons.account_balance_rounded;
    return Icons.receipt_long_rounded;
  }

  String pihakLabel() {
    if (isPiutang || isPelunasanPiutang) return "Nama Pelanggan";
    if (isUtang || isPelunasanUtang) return "Nama Supplier / Pihak";
    return "Nama Pihak";
  }

  String pihakHint() {
    if (isPiutang || isPelunasanPiutang) return "Contoh: Pak Budi";
    if (isUtang || isPelunasanUtang) return "Contoh: Supplier bahan baku";
    return "Contoh: Nama pihak terkait";
  }

  IconData subKategoriIcon(String value) {
    if (value == "Listrik") return Icons.electric_bolt_rounded;
    if (value == "Gaji") return Icons.people_alt_rounded;
    if (value == "Internet") return Icons.wifi_rounded;
    if (value == "Transport") return Icons.local_shipping_rounded;
    return Icons.tune_rounded;
  }

  String sumberDanaLabel() {
    if (isPelunasanUtang) return "Akun Pembayaran";
    if (isPelunasanPiutang) return "Akun Penerima";
    return "Sumber Dana";
  }

  // ── Reusable inline error text ───────────────────────────────────
  Widget _errorText(String key) {
    final msg = _errors[key];
    if (msg == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 13,
            color: AppColors.danger,
          ),
          const SizedBox(width: 5),
          Text(
            msg,
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
  // ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final selectedColor = kategoriColor(kategori);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          "Catat Manual",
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth > 620
              ? 620.0
              : constraints.maxWidth;

          return Center(
            child: SizedBox(
              width: maxWidth,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    headerCard(),
                    const SizedBox(height: 14),

                    // ── Nominal & Tanggal ──────────────────────────
                    sectionCard(
                      title: "Nominal & Tanggal",
                      icon: Icons.payments_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: nominalController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              RupiahInputFormatter(format),
                            ],
                            decoration: inputDecoration(
                              label: "Nominal Transaksi",
                              icon: Icons.payments_rounded,
                              hint: "Contoh: 50.000",
                              hasError: _errors['nominal'] != null,
                            ).copyWith(prefixText: "Rp "),
                          ),
                          _errorText('nominal'),
                          const SizedBox(height: 11),
                          dateButton(
                            label: "Tanggal Transaksi",
                            value: dateFormat.format(selectedDate),
                            icon: Icons.calendar_month_rounded,
                            onTap: pickDate,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ── Kategori ───────────────────────────────────
                    sectionCard(
                      title: "Kategori Transaksi",
                      icon: Icons.category_rounded,
                      tooltip:
                          "Kategori digunakan sistem untuk menentukan transaksi masuk ke pendapatan, modal, beban, piutang, atau utang.",
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: kategoriList
                                .map((e) => categoryChip(e))
                                .toList(),
                          ),
                          _errorText('kategori'),
                          const SizedBox(height: 13),
                          infoPreview(),
                          if (kategori == "Beban Operasional") ...[
                            const SizedBox(height: 13),
                            detailOperasional(),
                            _errorText('subKategori'),
                          ],
                        ],
                      ),
                    ),

                    // ── Data Pihak ─────────────────────────────────
                    pihakDanJatuhTempoCard(),

                    const SizedBox(height: 14),

                    // ── Keterangan ─────────────────────────────────
                    sectionCard(
                      title: "Keterangan",
                      icon: Icons.notes_rounded,
                      child: TextField(
                        controller: keteranganController,
                        maxLines: 3,
                        decoration: inputDecoration(
                          label: "Keterangan",
                          icon: Icons.notes_rounded,
                          hint:
                              "Contoh: beli bahan baku, bayar supplier, piutang pelanggan",
                        ),
                      ),
                    ),

                    // ── Pembayaran ─────────────────────────────────
                    pembayaranCard(),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : simpanTransaksi,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kategori == null
                              ? AppColors.primaryBlue
                              : selectedColor,
                          disabledBackgroundColor: AppColors.textLight,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.3,
                                ),
                              )
                            : const Text(
                                "Simpan Transaksi",
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Widgets ────────────────────────────────────────────────────────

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
      child: const Row(
        children: [
          Icon(Icons.receipt_long_rounded, color: Colors.white, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Catat Transaksi",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  "Masukkan pendapatan, modal, beban, utang, dan piutang",
                  style: TextStyle(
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

  Widget sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    String? tooltip,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionHeader(title, icon, tooltip: tooltip),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }

  Widget sectionHeader(String title, IconData icon, {String? tooltip}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.primaryBlue, size: 19),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
            ),
          ),
        ),
        if (tooltip != null)
          Tooltip(
            message: tooltip,
            triggerMode: TooltipTriggerMode.tap,
            showDuration: const Duration(seconds: 5),
            child: const Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: AppColors.textLight,
            ),
          ),
      ],
    );
  }

  InputDecoration inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
    Widget? suffixIcon,
    bool hasError = false,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(
        icon,
        size: 19,
        color: hasError ? AppColors.danger : AppColors.textGrey,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: hasError
          ? AppColors.danger.withOpacity(0.05)
          : AppColors.inputFill,
      labelStyle: TextStyle(
        color: hasError ? AppColors.danger : AppColors.textGrey,
        fontSize: 13,
      ),
      hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: hasError ? AppColors.danger : AppColors.border,
          width: hasError ? 1.2 : 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: hasError ? AppColors.danger : AppColors.primaryBlue,
          width: 1.1,
        ),
      ),
    );
  }

  Widget dateButton({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    bool hasError = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: hasError
              ? AppColors.danger.withOpacity(0.05)
              : AppColors.inputFill,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: hasError ? AppColors.danger : AppColors.border,
            width: hasError ? 1.2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: hasError ? AppColors.danger : AppColors.textGrey,
              size: 20,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: hasError ? AppColors.danger : AppColors.textGrey,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: TextStyle(
                      color: hasError ? AppColors.danger : AppColors.textDark,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: hasError ? AppColors.danger : AppColors.textGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget categoryChip(String label) {
    final active = kategori == label;
    final color = kategoriColor(label);

    return GestureDetector(
      onTap: () => pilihKategori(label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? color : AppColors.inputFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? color : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              kategoriIcon(label),
              size: 14,
              color: active ? Colors.white : color,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : AppColors.textDark,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget infoPreview() {
    final color = kategoriColor(kategori);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(kategoriIcon(kategori), color: color, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              kategoriInfo(kategori),
              style: TextStyle(
                color: color.withOpacity(0.95),
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget detailOperasional() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _errors['subKategori'] != null
              ? AppColors.danger
              : AppColors.border,
          width: _errors['subKategori'] != null ? 1.2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Detail Beban Operasional",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Pilih jenis biaya operasional yang ingin dicatat.",
            style: TextStyle(color: AppColors.textGrey, fontSize: 11.5),
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: subKategoriOperasional.map((item) {
              final active = subKategori == item;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    subKategori = item;
                    _clearError('subKategori');
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primaryBlue : AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: active ? AppColors.primaryBlue : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        subKategoriIcon(item),
                        size: 16,
                        color: active ? Colors.white : AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item,
                        style: TextStyle(
                          color: active ? Colors.white : AppColors.textDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget pihakDanJatuhTempoCard() {
    if (!butuhNamaPihak) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: sectionCard(
        title: "Data Pihak",
        icon: Icons.person_rounded,
        tooltip:
            "Data ini digunakan untuk mencatat pelanggan atau supplier yang berkaitan dengan utang dan piutang.",
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: namaPihakController,
              decoration: inputDecoration(
                label: pihakLabel(),
                icon: Icons.person_rounded,
                hint: pihakHint(),
                hasError: _errors['namaPihak'] != null,
              ),
            ),
            _errorText('namaPihak'),
            if (butuhJatuhTempo) ...[
              const SizedBox(height: 11),
              dateButton(
                label: "Jatuh Tempo",
                value: jatuhTempo == null
                    ? "Pilih tanggal jatuh tempo"
                    : dateFormat.format(jatuhTempo!),
                icon: Icons.event_available_rounded,
                onTap: pickJatuhTempo,
                hasError: _errors['jatuhTempo'] != null,
              ),
              _errorText('jatuhTempo'),
            ],
          ],
        ),
      ),
    );
  }

  Widget pembayaranCard() {
    if (!tampilPembayaran) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: sectionCard(
        title: "Pembayaran",
        icon: Icons.account_balance_wallet_rounded,
        tooltip:
            "Sumber dana menentukan transaksi masuk ke kas, bank, atau piutang.",
        child: LayoutBuilder(
          builder: (context, box) {
            final isSmall = box.maxWidth < 350;

            if (isSmall) {
              return Column(
                children: [
                  paymentBox(
                    label: "Metode Bayar",
                    value: metodeBayar,
                    items: metodeList,
                    icon: Icons.payments_outlined,
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => metodeBayar = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  paymentBox(
                    label: sumberDanaLabel(),
                    value: sumberDana,
                    items: sumberList,
                    icon: Icons.account_balance_rounded,
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => sumberDana = val);
                    },
                  ),
                ],
              );
            }

            return Row(
              children: [
                Expanded(
                  child: paymentBox(
                    label: "Metode Bayar",
                    value: metodeBayar,
                    items: metodeList,
                    icon: Icons.payments_outlined,
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => metodeBayar = val);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: paymentBox(
                    label: sumberDanaLabel(),
                    value: sumberDana,
                    items: sumberList,
                    icon: Icons.account_balance_rounded,
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => sumberDana = val);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget paymentBox({
    required String label,
    required String value,
    required List<String> items,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      dropdownColor: AppColors.card,
      items: items
          .map(
            (e) => DropdownMenuItem<String>(
              value: e,
              child: Text(e, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
      decoration: inputDecoration(label: label, icon: icon),
    );
  }
}

class RupiahInputFormatter extends TextInputFormatter {
  RupiahInputFormatter(this.format);

  final NumberFormat format;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final clean = newValue.text.replaceAll('.', '');

    if (clean.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final number = int.tryParse(clean);

    if (number == null) {
      return oldValue;
    }

    final formatted = format.format(number);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
