// ignore_for_file: unnecessary_underscores, unused_field, deprecated_member_use

import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/produk_service/produk_service.dart';
import '../../services/struk_service.dart';
import '../../theme/app_colors.dart';
import 'dart:ui' show lerpDouble;

class KasirPage extends StatefulWidget {
  const KasirPage({super.key});

  @override
  State<KasirPage> createState() => _KasirPageState();
}

class _KasirPageState extends State<KasirPage> with TickerProviderStateMixin {
  final ProdukService service = ProdukService();

  final GlobalKey _fabKey = GlobalKey();
  OverlayEntry? _flyOverlay;

  void _flyDotToCart(BuildContext itemContext) {
    final RenderBox? itemBox = itemContext.findRenderObject() as RenderBox?;
    final RenderBox? fabBox =
        _fabKey.currentContext?.findRenderObject() as RenderBox?;
    if (itemBox == null || fabBox == null) return;

    final itemPos = itemBox.localToGlobal(itemBox.size.center(Offset.zero));
    final fabPos = fabBox.localToGlobal(fabBox.size.center(Offset.zero));

    final animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) {
        return AnimatedBuilder(
          animation: animController,
          builder: (_, __) {
            final t = Curves.easeInOut.transform(animController.value);
            final x = lerpDouble(itemPos.dx, fabPos.dx, t)! - 14;
            final y = lerpDouble(itemPos.dy, fabPos.dy, t)! - 14;
            final scale = lerpDouble(1.0, 0.3, t)!;
            final opacity = lerpDouble(1.0, 0.0, t)!;
            return Positioned(
              left: x,
              top: y,
              child: Opacity(
                opacity: opacity,
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.fastfood_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    Overlay.of(context).insert(entry);
    animController.forward().then((_) {
      entry.remove();
      animController.dispose();
    });
  }

  final ValueNotifier<Map<String, Map<String, dynamic>>> cartNotifier =
      ValueNotifier({});

  Map<String, Map<String, dynamic>> get cart => cartNotifier.value;

  String searchQuery = "";
  String selectedKategori = "Semua";

  String metodeBayar = "Tunai";
  final TextEditingController bayarController = TextEditingController();

  late AnimationController _fabBounceController;
  late Animation<double> _fabScaleAnim;
  @override
  void initState() {
    super.initState();
    _fabBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fabScaleAnim =
        TweenSequence([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 40),
          TweenSequenceItem(tween: Tween(begin: 1.18, end: 0.92), weight: 30),
          TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 30),
        ]).animate(
          CurvedAnimation(parent: _fabBounceController, curve: Curves.easeOut),
        );
  }

  @override
  void dispose() {
    _fabBounceController.dispose();
    cartNotifier.dispose();
    bayarController.dispose();
    super.dispose();
  }

  int toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  String cleanText(dynamic value, {String fallback = "-"}) {
    final text = (value ?? "").toString().trim();
    if (text.isEmpty || text == "null") return fallback;
    return text;
  }

  String formatRupiah(num value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ".",
    );
  }

  int parseNominal(String value) {
    final clean = value.replaceAll('.', '').replaceAll(',', '').trim();
    return int.tryParse(clean) ?? 0;
  }

  String formatInputRupiah(String value) {
    final clean = value.replaceAll('.', '').replaceAll(',', '').trim();

    if (clean.isEmpty) return "";

    final number = int.tryParse(clean) ?? 0;

    return number.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ".",
    );
  }

  void updateBayarInput(String value, StateSetter setModalState) {
    final formatted = formatInputRupiah(value);

    bayarController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );

    setModalState(() {});
  }

  int getTotal() {
    int total = 0;

    for (var item in cart.values) {
      total += toInt(item['harga']) * toInt(item['qty']);
    }

    return total;
  }

  int getTotalItem() {
    int totalItem = 0;

    for (var item in cart.values) {
      totalItem += toInt(item['qty']);
    }

    return totalItem;
  }

  int getKembalian() {
    if (metodeBayar != "Tunai") return 0;

    final bayar = parseNominal(bayarController.text);
    return bayar - getTotal();
  }

  void showKasirMsg(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  List<BoxShadow> softShadow() {
    return [
      BoxShadow(
        color: Colors.black.withOpacity(0.045),
        blurRadius: 16,
        offset: const Offset(0, 8),
      ),
    ];
  }

  BoxDecoration cardDecoration({double radius = 24}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border.withOpacity(0.75)),
      boxShadow: softShadow(),
    );
  }

  // =============================
  // CART
  // =============================
  void addToCart(String id, Map<String, dynamic> data) {
    final int stok = toInt(data['stok']);

    if (stok <= 0) {
      showKasirMsg("Stok produk habis");
      return;
    }

    final int qtySekarang = toInt(cart[id]?['qty']);

    if (qtySekarang >= stok) {
      showKasirMsg("Stok tidak mencukupi");
      return;
    }

    final newCart = Map<String, Map<String, dynamic>>.from(cartNotifier.value);
    if (newCart.containsKey(id)) {
      newCart[id]!['qty'] = toInt(newCart[id]!['qty']) + 1;
    } else {
      newCart[id] = {
        "nama": data['nama'],
        "harga": toInt(data['harga']),
        "qty": 1,
        "stok": stok,
      };
    }
    cartNotifier.value = newCart;

    Future.delayed(const Duration(milliseconds: 420), () {
      if (mounted) _fabBounceController.forward(from: 0);
    });
  }

  void _showSuccessOverlay(int total, String metode, VoidCallback onLanjut) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.4), // tambah barrier gelap
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (_, anim, __, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
          child: FadeTransition(opacity: anim, child: child),
        );
      },
      pageBuilder: (_, __, ___) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Pembayaran Berhasil!",
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Rp ${formatRupiah(total)} via $metode",
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context); // tutup success overlay
                        onLanjut(); // baru buka invoice
                      },
                      child: const Text("Lihat Invoice"),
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

  void removeFromCart(String id) {
    final newCart = Map<String, Map<String, dynamic>>.from(cartNotifier.value);
    if (toInt(newCart[id]?['qty']) > 1) {
      newCart[id]!['qty'] = toInt(newCart[id]!['qty']) - 1;
    } else {
      newCart.remove(id);
    }
    cartNotifier.value = newCart;
  }

  void clearCart() {
    cartNotifier.value = {};
    bayarController.clear();
  }

  // =============================
  // FILTER
  // =============================

  List<QueryDocumentSnapshot> applyFilter(List<QueryDocumentSnapshot> docs) {
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      final nama = cleanText(data['nama'], fallback: "").toLowerCase();
      final kategori = cleanText(data['kategori'], fallback: "Umum");

      final matchSearch = nama.contains(searchQuery);

      if (selectedKategori == "Semua") return matchSearch;

      return matchSearch && kategori == selectedKategori;
    }).toList();
  }

  List<String> getCategories(List<QueryDocumentSnapshot> docs) {
    final categories = <String>{"Semua"};

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final kategori = cleanText(data['kategori'], fallback: "Umum");
      categories.add(kategori);
    }

    return categories.toList();
  }

  // =============================
  // TRANSAKSI
  // =============================

  Future<String> generateNoInv() async {
    final user = FirebaseAuth.instance.currentUser;
    final now = DateTime.now();

    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    Query query = FirebaseFirestore.instance
        .collection('transactions')
        .where(
          'createdAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
        )
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));

    if (user != null) {
      query = query.where('uid', isEqualTo: user.uid);
    }

    final snapshot = await query.get();
    final countToday = snapshot.docs.length + 1;

    final tanggal =
        "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}";

    final urutan = countToday.toString().padLeft(3, '0');

    return "INV-$tanggal-$urutan";
  }

  Future<Map<String, String>> getDataUsahaUser() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return {
        "namaUsaha": "Nama Angkringan Kamu",
        "alamat": "Jl. ....",
        "noHP": "Telp ....",
      };
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = doc.data();

    return {
      "namaUsaha": cleanText(
        data?['namaUsaha'],
        fallback: "Nama Angkringan Kamu",
      ),
      "alamat": cleanText(data?['alamat'], fallback: "Jl. ...."),
      "noHP": cleanText(data?['noHP'], fallback: "Telp ...."),
    };
  }

  Future<void> simpanTransaksiDenganUpdateStok({
    required User user,
    required String noInv,
    required List<Map<String, dynamic>> items,
    required int total,
    required int bayar,
    required int kembali,
    required int jumlahItem,
    required int jumlahJenisProduk,
    required Timestamp createdAt,
    required String metodeTransaksi,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final transactionRef = firestore.collection('transactions').doc();

    await firestore.runTransaction((trx) async {
      for (final item in items) {
        final produkId = item['produkId'].toString();
        final produkRef = firestore.collection('produk').doc(produkId);
        final produkSnapshot = await trx.get(produkRef);

        if (!produkSnapshot.exists) {
          throw Exception("Produk ${item['nama']} tidak ditemukan");
        }

        final produkData = produkSnapshot.data() as Map<String, dynamic>;

        if (produkData['uid'] != user.uid) {
          throw Exception("Produk ${item['nama']} bukan milik pengguna ini");
        }

        final int stokSaatIni = toInt(produkData['stok']);
        final int qty = toInt(item['qty']);

        if (qty <= 0) {
          throw Exception("Jumlah produk ${item['nama']} tidak valid");
        }

        if (stokSaatIni < qty) {
          throw Exception(
            "Stok ${item['nama']} tidak cukup. Stok tersisa $stokSaatIni",
          );
        }
      }

      trx.set(transactionRef, {
        "uid": user.uid,
        "no_inv": noInv,
        "items": items,

        "total": total,
        "bayar": bayar,
        "kembali": kembali,

        "jumlahItem": jumlahItem,
        "jumlahJenisProduk": jumlahJenisProduk,

        "metode": metodeTransaksi,
        "akun": metodeTransaksi == "Transfer" ? "bank" : "kas",
        "sumber": metodeTransaksi == "Transfer" ? "Bank" : "Kas Tunai",

        "type": "income",
        "kategori": "Pendapatan Usaha",
        "subKategori": null,
        "keterangan": "Transaksi kasir",

        "namaPihak": null,
        "jatuhTempo": null,
        "status": "lunas",

        "createdAt": createdAt,
      });

      for (final item in items) {
        final produkId = item['produkId'].toString();
        final produkRef = firestore.collection('produk').doc(produkId);
        final int qty = toInt(item['qty']);

        trx.update(produkRef, {
          "stok": FieldValue.increment(-qty),
          "sold": FieldValue.increment(qty),
        });
      }
    });
  }

  Future<void> simpanTransaksi() async {
    if (cart.isEmpty) {
      showKasirMsg("Keranjang masih kosong");
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showKasirMsg("Sesi login tidak ditemukan. Silakan login ulang.");
      return;
    }

    final selectedMetode = metodeBayar;
    final total = getTotal();

    final bayar = selectedMetode == "Tunai"
        ? parseNominal(bayarController.text)
        : total;

    final kembali = selectedMetode == "Tunai" ? bayar - total : 0;

    if (selectedMetode == "Tunai" && bayar < total) {
      final kurang = total - bayar;
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.money_off_rounded,
                      color: AppColors.danger,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Uang Tidak Cukup!",
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Uang yang dibayarkan masih kurang\nRp ${formatRupiah(kurang)}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      "Bayar: Rp ${formatRupiah(bayar)}  •  Total: Rp ${formatRupiah(total)}",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        "Oke, Perbaiki Pembayaran",
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return;
    }

    // Konfirmasi transfer sebelum proses transaksi
    if (selectedMetode == "Transfer") {
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_rounded,
                      color: AppColors.primaryBlue,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Cek Pembayaran Transfer",
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Pastikan pembayaran transfer sudah diterima sebelum melanjutkan transaksi.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.warning.withOpacity(0.25),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.warning,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Jika belum diterima, batalkan dan minta pelanggan menyelesaikan pembayaran terlebih dahulu.",
                            style: TextStyle(
                              color: AppColors.warning,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context, false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textGrey,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "Belum Diterima",
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            "Sudah Diterima",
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

      if (confirmed != true) return;
    }

    final noInv = await generateNoInv();
    final createdAt = Timestamp.now();
    final waktuTransaksi = DateTime.now();

    final items = cart.entries.map((e) {
      final qty = toInt(e.value['qty']);
      final harga = toInt(e.value['harga']);

      return {
        "produkId": e.key,
        "nama": e.value['nama'],
        "qty": qty,
        "harga": harga,
        "subtotal": qty * harga,
      };
    }).toList();

    final jumlahItem = getTotalItem();
    final jumlahJenisProduk = items.length;
    final dataUsaha = await getDataUsahaUser();

    try {
      await simpanTransaksiDenganUpdateStok(
        user: user,
        noInv: noInv,
        items: items,
        total: total,
        bayar: bayar,
        kembali: kembali,
        jumlahItem: jumlahItem,
        jumlahJenisProduk: jumlahJenisProduk,
        createdAt: createdAt,
        metodeTransaksi: selectedMetode,
      );
    } catch (e) {
      showKasirMsg(e.toString().replaceFirst('Exception: ', ''));
      return;
    }

    if (!mounted) return;

    clearCart();
    _showSuccessOverlay(total, selectedMetode, () {
      if (!mounted) return;
      showInvoiceDialog(
        noInv: noInv,
        namaUsaha: dataUsaha['namaUsaha']!,
        alamat: dataUsaha['alamat']!,
        noHP: dataUsaha['noHP']!,
        items: items,
        total: total,
        bayar: bayar,
        kembali: kembali,
        metode: selectedMetode,
        waktuTransaksi: waktuTransaksi,
      );
    });
  }

  Future<void> handleSimpanInvoice({
    required String noInv,
    required String namaUsaha,
    required String alamat,
    required String noHP,
    required String metode,
    required int total,
    required int bayar,
    required int kembali,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final File file = await StrukService.saveInvoice(
        noInv: noInv,
        namaToko: namaUsaha,
        alamat: alamat,
        noHP: noHP,
        metode: metode,
        total: total,
        bayar: bayar,
        kembali: kembali,
        items: items,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Invoice berhasil disimpan"),
          action: SnackBarAction(
            label: "Buka",
            onPressed: () {
              StrukService.openInvoiceFile(file);
            },
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Gagal menyimpan invoice")));
    }
  }

  // =============================
  // INVOICE DIALOG
  // =============================

  String formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return "$hour:$minute";
  }

  void showInvoiceDialog({
    required String noInv,
    required String namaUsaha,
    required String alamat,
    required String noHP,
    required List<Map<String, dynamic>> items,
    required int total,
    required int bayar,
    required int kembali,
    required String metode,
    required DateTime waktuTransaksi,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 24,
          ),
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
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
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.22),
                            ),
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),

                        const SizedBox(width: 13),

                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Transaksi Berhasil",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Invoice siap dibagikan atau dicetak",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          onPressed: () => Navigator.pop(dialogContext),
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
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Column(
                              children: [
                                Text(
                                  namaUsaha,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textDark,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  alamat,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textGrey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  noHP.startsWith("Telp")
                                      ? noHP
                                      : "Telp. $noHP",
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textGrey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.lightBlue,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.primaryBlue.withOpacity(0.12),
                              ),
                            ),
                            child: Column(
                              children: [
                                invoiceInfoLine("No Invoice", noInv),
                                invoiceInfoLine("Metode", metode),
                                invoiceInfoLine(
                                  "Waktu",
                                  formatTime(waktuTransaksi),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          const Text(
                            "Detail Produk",
                            style: TextStyle(
                              color: AppColors.textDark,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),

                          const SizedBox(height: 10),

                          ...items.map((item) => invoiceItem(item)),

                          const SizedBox(height: 14),

                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.softBlue,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                totalLine("Total", total, bold: true),
                                if (metode == "Tunai") ...[
                                  const SizedBox(height: 8),
                                  totalLine("Bayar", bayar),
                                  const SizedBox(height: 8),
                                  totalLine("Kembalian", kembali),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      border: Border(
                        top: BorderSide(
                          color: AppColors.border.withOpacity(0.8),
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await StrukService.printInvoice(
                                      noInv: noInv,
                                      namaToko: namaUsaha,
                                      alamat: alamat,
                                      noHP: noHP,
                                      metode: metode,
                                      total: total,
                                      bayar: bayar,
                                      kembali: kembali,
                                      items: items,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.print_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    "Print",
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    await StrukService.shareInvoice(
                                      noInv: noInv,
                                      namaToko: namaUsaha,
                                      alamat: alamat,
                                      noHP: noHP,
                                      metode: metode,
                                      total: total,
                                      bayar: bayar,
                                      kembali: kembali,
                                      items: items,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.ios_share_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    "Bagikan",
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await handleSimpanInvoice(
                                      noInv: noInv,
                                      namaUsaha: namaUsaha,
                                      alamat: alamat,
                                      noHP: noHP,
                                      metode: metode,
                                      total: total,
                                      bayar: bayar,
                                      kembali: kembali,
                                      items: items,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.save_alt_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    "Simpan",
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text(
                                    "Selesai",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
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
      },
    );
  }

  Widget invoiceInfoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              ": $value",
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

  Widget invoiceItem(Map<String, dynamic> item) {
    final nama = cleanText(item['nama']);
    final qty = toInt(item['qty']);
    final harga = toInt(item['harga']);
    final subtotal = toInt(item['subtotal']);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withOpacity(0.8)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                qty.toString(),
                style: const TextStyle(
                  color: AppColors.primaryBlue,
                  fontSize: 12,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "$qty x Rp ${formatRupiah(harga)}",
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          Text(
            "Rp ${formatRupiah(subtotal)}",
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget totalLine(String label, int value, {bool bold = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              fontSize: bold ? 14 : 12.5,
            ),
          ),
        ),
        Text(
          "Rp ${formatRupiah(value)}",
          style: TextStyle(
            color: bold ? AppColors.primaryBlue : AppColors.textDark,
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 15 : 12.5,
          ),
        ),
      ],
    );
  }

  // =============================
  // CART SHEET
  // =============================

  void showCartSheet() {
    final sheetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      transitionAnimationController: sheetController,

      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
            final screenHeight = MediaQuery.sizeOf(context).height;

            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: keyboardHeight),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: screenHeight * 0.78),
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

                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: const Icon(
                                Icons.shopping_cart_rounded,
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
                                    "Keranjang Kasir",
                                    style: TextStyle(
                                      color: AppColors.textDark,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "${getTotalItem()} item siap diproses",
                                    style: const TextStyle(
                                      color: AppColors.textGrey,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            if (cart.isNotEmpty)
                              TextButton(
                                onPressed: () {
                                  clearCart();
                                  setModalState(() {});
                                  Navigator.pop(context);
                                },
                                child: const Text("Kosongkan"),
                              ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        if (cart.isEmpty)
                          emptyCartState()
                        else
                          Flexible(
                            child: Container(
                              constraints: BoxConstraints(
                                maxHeight: screenHeight * 0.24,
                              ),
                              child: ListView(
                                shrinkWrap: true,
                                children: cart.entries.map((entry) {
                                  return cartItemCompact(
                                    id: entry.key,
                                    item: entry.value,
                                    setModalState: setModalState,
                                  );
                                }).toList(),
                              ),
                            ),
                          ),

                        const SizedBox(height: 10),

                        Row(
                          children: [
                            Expanded(
                              child: methodChip(
                                label: "Tunai",
                                icon: Icons.payments_rounded,
                                active: metodeBayar == "Tunai",
                                onTap: () {
                                  setState(() => metodeBayar = "Tunai");
                                  setModalState(() {});
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: methodChip(
                                label: "Transfer",
                                icon: Icons.account_balance_rounded,
                                active: metodeBayar == "Transfer",
                                onTap: () {
                                  setState(() => metodeBayar = "Transfer");
                                  setModalState(() {});
                                },
                              ),
                            ),
                          ],
                        ),

                        if (metodeBayar == "Tunai") ...[
                          const SizedBox(height: 10),

                          SizedBox(
                            height: 52,
                            child: TextField(
                              controller: bayarController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (value) {
                                updateBayarInput(value, setModalState);
                              },
                              decoration: const InputDecoration(
                                labelText: "Uang Bayar",
                                hintText: "Contoh: 10.000",
                                prefixIcon: Icon(Icons.payments_rounded),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: getKembalian() < 0
                                  ? AppColors.danger.withOpacity(0.08)
                                  : AppColors.success.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    getKembalian() < 0
                                        ? "Uang kurang"
                                        : "Kembalian",
                                    style: TextStyle(
                                      color: getKembalian() < 0
                                          ? AppColors.danger
                                          : AppColors.success,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                Text(
                                  "Rp ${formatRupiah(getKembalian().abs())}",
                                  style: TextStyle(
                                    color: getKembalian() < 0
                                        ? AppColors.danger
                                        : AppColors.success,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 10),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  "Total Belanja",
                                  style: TextStyle(
                                    color: AppColors.textDark,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Text(
                                "Rp ${formatRupiah(getTotal())}",
                                style: const TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 10),

                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: cart.isEmpty
                                ? null
                                : () {
                                    Navigator.pop(context);
                                    simpanTransaksi();
                                  },
                            icon: const Icon(Icons.check_circle_rounded),
                            label: const Text("Bayar Sekarang"),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget emptyCartState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(radius: 22),
      child: const Column(
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            color: AppColors.primaryBlue,
            size: 42,
          ),
          SizedBox(height: 10),
          Text(
            "Keranjang masih kosong",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            "Tambahkan produk dari daftar menu terlebih dahulu.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget cartItemCompact({
    required String id,
    required Map<String, dynamic> item,
    required StateSetter setModalState,
  }) {
    final qty = toInt(item['qty']);
    final harga = toInt(item['harga']);

    return TweenAnimationBuilder<double>(
      key: ValueKey(id), // penting! tiap item punya key sendiri
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(24 * (1 - value), 0), // slide dari kanan
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: cardDecoration(radius: 16),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.fastfood_rounded,
                color: AppColors.primaryBlue,
                size: 18,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cleanText(item['nama']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Rp ${formatRupiah(harga)}",
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            qtyButton(
              icon: Icons.remove_rounded,
              onTap: () {
                removeFromCart(id);
                setModalState(() {});
              },
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                qty.toString(),
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),

            qtyButton(
              icon: Icons.add_rounded,
              onTap: () {
                addToCart(id, item);
                setModalState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget qtyButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryBlue.withOpacity(0.15)),
        ),
        child: Icon(icon, color: AppColors.primaryBlue, size: 18),
      ),
    );
  }

  Widget paymentMethodSelector(StateSetter setModalState) {
    return Row(
      children: [
        Expanded(
          child: methodChip(
            label: "Tunai",
            icon: Icons.payments_rounded,
            active: metodeBayar == "Tunai",
            onTap: () {
              setState(() => metodeBayar = "Tunai");
              setModalState(() {});
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: methodChip(
            label: "Transfer",
            icon: Icons.account_balance_rounded,
            active: metodeBayar == "Transfer",
            onTap: () {
              setState(() => metodeBayar = "Transfer");
              setModalState(() {});
            },
          ),
        ),
      ],
    );
  }

  Widget methodChip({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          gradient: active ? AppColors.primaryGradient : null,
          color: active ? null : Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: active ? Colors.transparent : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: active ? Colors.white : AppColors.primaryBlue,
              size: 18,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : AppColors.textDark,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =============================
  // MAIN UI
  // =============================

  Widget buildHeader() {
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
            "Mode Kasir",
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            "Pilih produk, hitung transaksi, dan cetak invoice dengan cepat.",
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

  Widget buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: cardDecoration(radius: 18),
      child: TextField(
        onChanged: (value) {
          setState(() {
            searchQuery = value.toLowerCase();
          });
        },
        decoration: const InputDecoration(
          hintText: "Cari produk...",
          prefixIcon: Icon(Icons.search_rounded),
          border: InputBorder.none,
          filled: false,
          contentPadding: EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget kategoriChip(String text) {
    final isActive = selectedKategori == text;

    return Padding(
      padding: const EdgeInsets.only(right: 9),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () {
          setState(() {
            selectedKategori = text;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            gradient: isActive ? AppColors.primaryGradient : null,
            color: isActive ? null : Colors.white,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: isActive ? Colors.transparent : AppColors.border,
            ),
            boxShadow: isActive ? softShadow() : [],
          ),
          child: Text(
            text,
            style: TextStyle(
              color: isActive ? Colors.white : AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget categoryList(List<String> categories) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(children: categories.map(kategoriChip).toList()),
    );
  }

  Widget productPlaceholder() {
    return Container(
      color: AppColors.lightBlue,
      child: const Center(
        child: Icon(
          Icons.fastfood_rounded,
          color: AppColors.primaryBlue,
          size: 40,
        ),
      ),
    );
  }

  Widget productCard({required String id, required Map<String, dynamic> data}) {
    final nama = cleanText(data['nama']);
    final harga = toInt(data['harga']);
    final image = cleanText(data['imageUrl'], fallback: "");
    final stok = toInt(data['stok']);
    final kategori = cleanText(data['kategori'], fallback: "Umum");

    final bool isOut = stok <= 0;
    final bool lowStock = stok > 0 && stok <= 5;

    final Color stockColor = isOut
        ? AppColors.danger
        : lowStock
        ? AppColors.warning
        : AppColors.success;

    final String stockLabel = isOut
        ? "Habis"
        : lowStock
        ? "Menipis"
        : "Tersedia";

    return Container(
      decoration: cardDecoration(radius: 22),
      clipBehavior: Clip.antiAlias,
      child: Builder(
        builder: (innerContext) => InkWell(
          onTap: isOut
              ? null
              : () {
                  _flyDotToCart(innerContext); // ← context dari posisi card
                  addToCart(id, data);
                },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: image.isNotEmpty
                          ? Image.network(
                              image,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return productPlaceholder();
                              },
                            )
                          : productPlaceholder(),
                    ),

                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.92),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          kategori,
                          style: const TextStyle(
                            color: AppColors.textDark,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      "Rp ${formatRupiah(harga)}",
                      style: const TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: stockColor.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              "$stockLabel • $stok",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: stockColor,
                                fontWeight: FontWeight.w900,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            gradient: isOut ? null : AppColors.primaryGradient,
                            color: isOut ? AppColors.border : null,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            isOut ? Icons.block_rounded : Icons.add_rounded,
                            color: isOut ? AppColors.textGrey : Colors.white,
                            size: 19,
                          ),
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

  Widget miniCartBar() {
    return ScaleTransition(
      // <-- tambah wrapper ini
      scale: _fabScaleAnim,
      child: GestureDetector(
        onTap: showCartSheet,
        child: Container(
          key: _fabKey,
          padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.primaryBlue.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.14),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.shopping_cart_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),

                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 22,
                        minHeight: 22,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          getTotalItem().toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 9),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Keranjang",
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    "Rp ${formatRupiah(getTotal())}",
                    style: const TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget emptyProductState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 130),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: cardDecoration(radius: 26),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 44,
              color: AppColors.primaryBlue,
            ),
            SizedBox(height: 12),
            Text(
              "Produk belum tersedia",
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 7),
            Text(
              "Tambahkan produk terlebih dahulu agar bisa digunakan pada mode kasir.",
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
    );
  }

  Widget loadingState() {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primaryBlue),
    );
  }

  Widget errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: cardDecoration(radius: 26),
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
                "Gagal Memuat Produk",
                style: TextStyle(
                  color: AppColors.textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 7),
              Text(
                "Terjadi kesalahan saat mengambil data produk.",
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

  int productCrossAxisCount(double width) {
    if (width >= 900) return 3;
    if (width >= 420) return 2;
    return 2;
  }

  double productAspectRatio(double width) {
    if (width < 360) return 0.72;
    if (width >= 600) return 0.78;
    return 0.74;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,

      floatingActionButton: ValueListenableBuilder(
        valueListenable: cartNotifier,
        builder: (context, cartValue, _) {
          if (cartValue.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 92),
            child: miniCartBar(),
          );
        },
      ),

      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: service.getProduk(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Column(
                children: [
                  buildHeader(),
                  Expanded(child: loadingState()),
                ],
              );
            }

            if (snapshot.hasError) {
              return Column(
                children: [
                  buildHeader(),
                  Expanded(child: errorState()),
                ],
              );
            }

            final docs = snapshot.data?.docs ?? [];
            final filtered = applyFilter(docs);
            final categories = getCategories(docs);

            return Column(
              children: [
                buildHeader(),

                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(bottom: cart.isEmpty ? 116 : 150),
                    children: [
                      buildSearchBar(),
                      categoryList(categories),

                      const SizedBox(height: 14),

                      if (filtered.isEmpty)
                        emptyProductState()
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;

                            return GridView.builder(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filtered.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: productCrossAxisCount(
                                      width,
                                    ),
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: productAspectRatio(width),
                                  ),
                              itemBuilder: (context, index) {
                                final doc = filtered[index];
                                final data = doc.data() as Map<String, dynamic>;

                                return productCard(id: doc.id, data: data);
                              },
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
