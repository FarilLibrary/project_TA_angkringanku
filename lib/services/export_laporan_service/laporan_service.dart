import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LaporanData {
  double pendapatan;
  double hpp;
  Map<String, double> bebanOperasional;
  double bebanSewa;
  double totalBebanUsaha;
  double labaKotor;
  double labaBersih;
  double pajak;
  double labaSetelahPajak;

  double kas;
  double bank;
  double piutang;
  double totalAset;

  double utangUsaha;
  double utangPajak;
  double liabilitas;

  double modal;
  double labaDitahan;
  double totalEkuitas;

  List<Map<String, dynamic>> transaksi;
  List<String> calk;

  LaporanData({
    required this.pendapatan,
    required this.hpp,
    required this.bebanOperasional,
    required this.bebanSewa,
    required this.totalBebanUsaha,
    required this.labaKotor,
    required this.labaBersih,
    required this.pajak,
    required this.labaSetelahPajak,
    required this.kas,
    required this.bank,
    required this.piutang,
    required this.totalAset,
    required this.utangUsaha,
    required this.utangPajak,
    required this.liabilitas,
    required this.modal,
    required this.labaDitahan,
    required this.totalEkuitas,
    required this.transaksi,
    required this.calk,
  });
}

class LaporanService {
  static Future<LaporanData> generate(DateTime start, DateTime end) async {
    final current = await _hitungPeriode(start, end);

    final prevStart = DateTime(start.year, start.month - 1, 1);
    final prevEnd = DateTime(start.year, start.month, 0, 23, 59, 59);
    final previous = await _hitungPeriode(prevStart, prevEnd);

    final posisiKumulatif = await _hitungPosisiKeuanganKumulatif(end);

    final calk = _generateSmartInsight(
      currentLaba: current['labaBersih'],
      previousLaba: previous['labaBersih'],
      hasPreviousData: previous['transaksi'].isNotEmpty,
      pendapatan: current['pendapatan'],
      totalAset: posisiKumulatif['totalAset'],
      totalBeban: current['totalBebanUsaha'],
      piutang: posisiKumulatif['piutang'],
      liabilitas: posisiKumulatif['liabilitas'],
    );

    return LaporanData(
      pendapatan: current['pendapatan'],
      hpp: current['hpp'],
      bebanOperasional: current['bebanOperasional'],
      bebanSewa: current['bebanSewa'],
      totalBebanUsaha: current['totalBebanUsaha'],
      labaKotor: current['labaKotor'],
      labaBersih: current['labaBersih'],
      pajak: current['pajak'],
      labaSetelahPajak: current['labaSetelahPajak'],

      kas: posisiKumulatif['kas'],
      bank: posisiKumulatif['bank'],
      piutang: posisiKumulatif['piutang'],
      totalAset: posisiKumulatif['totalAset'],
      utangUsaha: posisiKumulatif['utangUsaha'],
      utangPajak: posisiKumulatif['utangPajak'],
      liabilitas: posisiKumulatif['liabilitas'],
      modal: posisiKumulatif['modal'],
      labaDitahan: posisiKumulatif['labaDitahan'],
      totalEkuitas: posisiKumulatif['totalEkuitas'],

      transaksi: current['transaksi'],
      calk: calk,
    );
  }

  static Future<Map<String, dynamic>> _hitungPeriode(
    DateTime start,
    DateTime end,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return _emptyResult();

    final snapshot = await FirebaseFirestore.instance
        .collection('transactions')
        .where('uid', isEqualTo: user.uid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    double pendapatan = 0;
    double hpp = 0;
    Map<String, double> bebanOperasional = {};
    double bebanSewa = 0;

    double kas = 0;
    double bank = 0;
    double piutang = 0;
    double utangUsaha = 0;
    double modal = 0;

    List<Map<String, dynamic>> transaksi = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();

      final kategori = _normalizeKategori(data['kategori']);
      final type = _normalizeType(data['type'], kategori);
      final akun = _normalizeAkun(data['akun']);
      final subKategori = (data['subKategori'] ?? 'Lainnya').toString();
      final total = _toDouble(data['total']);

      transaksi.add({...data, "id": doc.id});

      // =========================
      // LABA RUGI
      // =========================

      if (type == 'income' || type == 'piutang') {
        pendapatan += total;
      }

      if (type == 'modal') {
        modal += total;
      }

      if (type == 'expense') {
        if (kategori == "Beban Bahan Baku") {
          hpp += total;
        } else if (kategori == "Beban Sewa") {
          bebanSewa += total;
        } else if (kategori == "Beban Operasional") {
          bebanOperasional[subKategori] =
              (bebanOperasional[subKategori] ?? 0) + total;
        } else {
          bebanOperasional["Lainnya"] =
              (bebanOperasional["Lainnya"] ?? 0) + total;
        }
      }

      // Utang usaha dianggap sebagai beban yang belum dibayar.
      if (type == 'utang') {
        bebanOperasional["Usaha Belum Dibayar"] =
            (bebanOperasional["Usaha Belum Dibayar"] ?? 0) + total;
      }

      // =========================
      // POSISI KEUANGAN PERIODE
      // =========================

      if (type == 'income' || type == 'modal') {
        if (akun == 'kas') kas += total;
        if (akun == 'bank') bank += total;
        if (akun == 'piutang') piutang += total;
      } else if (type == 'expense') {
        if (akun == 'kas') kas -= total;
        if (akun == 'bank') bank -= total;
        if (akun == 'piutang') piutang -= total;
      } else if (type == 'piutang') {
        piutang += total;
      } else if (type == 'pelunasan_piutang') {
        if (akun == 'kas') kas += total;
        if (akun == 'bank') bank += total;
        piutang -= total;
      } else if (type == 'utang') {
        utangUsaha += total;
      } else if (type == 'pelunasan_utang') {
        if (akun == 'kas') kas -= total;
        if (akun == 'bank') bank -= total;
        utangUsaha -= total;
      }
    }

    final totalBebanOperasional = bebanOperasional.values.fold(
      0.0,
      (a, b) => a + b,
    );

    final totalBebanUsaha = totalBebanOperasional + bebanSewa;
    final labaKotor = pendapatan - hpp;
    final labaBersih = labaKotor - totalBebanUsaha;

    final pajak = pendapatan > 0 ? pendapatan * 0.005 : 0.0;
    final labaSetelahPajak = labaBersih - pajak;

    final utangPajak = pajak;
    final liabilitas = utangUsaha + utangPajak;

    final totalAset = kas + bank + piutang;
    final labaDitahan = labaSetelahPajak;
    final totalEkuitas = modal + labaDitahan;

    return {
      'pendapatan': pendapatan,
      'hpp': hpp,
      'bebanOperasional': bebanOperasional,
      'bebanSewa': bebanSewa,
      'totalBebanUsaha': totalBebanUsaha,
      'labaKotor': labaKotor,
      'labaBersih': labaBersih,
      'pajak': pajak,
      'labaSetelahPajak': labaSetelahPajak,
      'kas': kas,
      'bank': bank,
      'piutang': piutang,
      'totalAset': totalAset,
      'utangUsaha': utangUsaha,
      'utangPajak': utangPajak,
      'liabilitas': liabilitas,
      'modal': modal,
      'labaDitahan': labaDitahan,
      'totalEkuitas': totalEkuitas,
      'transaksi': transaksi,
    };
  }

  static Future<Map<String, dynamic>> _hitungPosisiKeuanganKumulatif(
    DateTime end,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return _emptyPosisiKeuangan();

    final snapshot = await FirebaseFirestore.instance
        .collection('transactions')
        .where('uid', isEqualTo: user.uid)
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    double pendapatan = 0;
    double hpp = 0;
    double totalBebanUsaha = 0;

    double kas = 0;
    double bank = 0;
    double piutang = 0;
    double utangUsaha = 0;
    double modal = 0;

    for (var doc in snapshot.docs) {
      final data = doc.data();

      final kategori = _normalizeKategori(data['kategori']);
      final type = _normalizeType(data['type'], kategori);
      final akun = _normalizeAkun(data['akun']);
      final total = _toDouble(data['total']);

      // =========================
      // LABA RUGI KUMULATIF
      // =========================

      if (type == 'income' || type == 'piutang') {
        pendapatan += total;
      }

      if (type == 'modal') {
        modal += total;
      }

      if (type == 'expense') {
        if (kategori == "Beban Bahan Baku") {
          hpp += total;
        } else {
          totalBebanUsaha += total;
        }
      }

      if (type == 'utang') {
        totalBebanUsaha += total;
      }

      // =========================
      // POSISI KEUANGAN KUMULATIF
      // =========================

      if (type == 'income' || type == 'modal') {
        if (akun == 'kas') kas += total;
        if (akun == 'bank') bank += total;
        if (akun == 'piutang') piutang += total;
      } else if (type == 'expense') {
        if (akun == 'kas') kas -= total;
        if (akun == 'bank') bank -= total;
        if (akun == 'piutang') piutang -= total;
      } else if (type == 'piutang') {
        piutang += total;
      } else if (type == 'pelunasan_piutang') {
        if (akun == 'kas') kas += total;
        if (akun == 'bank') bank += total;
        piutang -= total;
      } else if (type == 'utang') {
        utangUsaha += total;
      } else if (type == 'pelunasan_utang') {
        if (akun == 'kas') kas -= total;
        if (akun == 'bank') bank -= total;
        utangUsaha -= total;
      }
    }

    final labaKotor = pendapatan - hpp;
    final labaBersih = labaKotor - totalBebanUsaha;

    final pajak = pendapatan > 0 ? pendapatan * 0.005 : 0.0;
    final labaDitahan = labaBersih - pajak;

    final utangPajak = pajak;
    final liabilitas = utangUsaha + utangPajak;

    final totalAset = kas + bank + piutang;
    final totalEkuitas = modal + labaDitahan;

    return {
      'kas': kas,
      'bank': bank,
      'piutang': piutang,
      'totalAset': totalAset,
      'utangUsaha': utangUsaha,
      'utangPajak': utangPajak,
      'liabilitas': liabilitas,
      'modal': modal,
      'labaDitahan': labaDitahan,
      'totalEkuitas': totalEkuitas,
    };
  }

  static Map<String, dynamic> _emptyResult() {
    return {
      'pendapatan': 0.0,
      'hpp': 0.0,
      'bebanOperasional': <String, double>{},
      'bebanSewa': 0.0,
      'totalBebanUsaha': 0.0,
      'labaKotor': 0.0,
      'labaBersih': 0.0,
      'pajak': 0.0,
      'labaSetelahPajak': 0.0,
      'kas': 0.0,
      'bank': 0.0,
      'piutang': 0.0,
      'totalAset': 0.0,
      'utangUsaha': 0.0,
      'utangPajak': 0.0,
      'liabilitas': 0.0,
      'modal': 0.0,
      'labaDitahan': 0.0,
      'totalEkuitas': 0.0,
      'transaksi': <Map<String, dynamic>>[],
    };
  }

  static Map<String, dynamic> _emptyPosisiKeuangan() {
    return {
      'kas': 0.0,
      'bank': 0.0,
      'piutang': 0.0,
      'totalAset': 0.0,
      'utangUsaha': 0.0,
      'utangPajak': 0.0,
      'liabilitas': 0.0,
      'modal': 0.0,
      'labaDitahan': 0.0,
      'totalEkuitas': 0.0,
    };
  }

  static String _normalizeKategori(dynamic value) {
    final text = (value ?? '').toString().trim();
    final lower = text.toLowerCase();

    if (lower.contains('pendapatan')) return 'Pendapatan Usaha';
    if (lower.contains('modal')) return 'Modal';
    if (lower.contains('bahan baku') || lower.contains('hpp')) {
      return 'Beban Bahan Baku';
    }
    if (lower.contains('sewa')) return 'Beban Sewa';
    if (lower.contains('pelunasan piutang')) return 'Pelunasan Piutang';
    if (lower.contains('piutang')) return 'Piutang Usaha';
    if (lower.contains('pelunasan utang')) return 'Pelunasan Utang';
    if (lower.contains('utang')) return 'Utang Usaha';
    if (lower.contains('operasional')) return 'Beban Operasional';

    return text.isEmpty ? 'Lainnya' : text;
  }

  static String _normalizeType(dynamic value, String kategori) {
    final text = (value ?? '').toString().trim().toLowerCase();

    if (text == 'income' || text == 'pemasukan') return 'income';
    if (text == 'expense' || text == 'pengeluaran') return 'expense';
    if (text == 'modal') return 'modal';
    if (text == 'piutang') return 'piutang';
    if (text == 'pelunasan_piutang') return 'pelunasan_piutang';
    if (text == 'utang') return 'utang';
    if (text == 'pelunasan_utang') return 'pelunasan_utang';

    final kat = kategori.toLowerCase();

    if (kat.contains('pendapatan')) return 'income';
    if (kat.contains('modal')) return 'modal';
    if (kat.contains('pelunasan piutang')) return 'pelunasan_piutang';
    if (kat.contains('piutang')) return 'piutang';
    if (kat.contains('pelunasan utang')) return 'pelunasan_utang';
    if (kat.contains('utang')) return 'utang';

    return 'expense';
  }

  static String _normalizeAkun(dynamic value) {
    final text = (value ?? '').toString().trim().toLowerCase();

    if (text.contains('bank') || text.contains('transfer')) return 'bank';
    if (text.contains('piutang')) return 'piutang';
    if (text.contains('utang')) return 'utang';
    if (text.contains('kas') ||
        text.contains('tunai') ||
        text.contains('cash')) {
      return 'kas';
    }

    // Kalau data lama akun-nya kosong, default dianggap kas.
    return 'kas';
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  static List<String> _generateSmartInsight({
    required double currentLaba,
    required double previousLaba,
    required bool hasPreviousData,
    required double pendapatan,
    required double totalAset,
    required double totalBeban,
    required double piutang,
    required double liabilitas,
  }) {
    List<String> calk = [];

    String formatRupiah(double value) {
      final angka = value
          .abs()
          .toStringAsFixed(0)
          .replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (match) => '${match[1]}.',
          );

      return value < 0 ? "-Rp $angka" : "Rp $angka";
    }

    if (!hasPreviousData) {
      if (currentLaba > 0) {
        calk.add(
          "Pada periode ini usaha memperoleh laba sebesar ${formatRupiah(currentLaba)}, namun belum terdapat data periode sebelumnya sebagai pembanding.",
        );
      } else if (currentLaba == 0) {
        calk.add(
          "Pada periode ini usaha berada pada kondisi impas, namun belum terdapat data periode sebelumnya sebagai pembanding.",
        );
      } else {
        calk.add(
          "Pada periode ini usaha mengalami kerugian sebesar ${formatRupiah(currentLaba)}, namun belum terdapat data periode sebelumnya sebagai pembanding.",
        );
      }
    } else {
      final selisih = currentLaba - previousLaba;

      double persentase = 0.0;
      if (previousLaba != 0) {
        persentase = (selisih / previousLaba.abs()) * 100;
      }

      final persenText = "${persentase.abs().toStringAsFixed(1)}%";

      if (previousLaba < 0 && currentLaba > 0) {
        calk.add(
          "Laba periode ini berubah dari rugi ${formatRupiah(previousLaba)} pada periode sebelumnya menjadi laba ${formatRupiah(currentLaba)} pada periode ini. Hal ini menunjukkan perbaikan kinerja sebesar ${formatRupiah(selisih)}.",
        );
      } else if (previousLaba > 0 && currentLaba < 0) {
        calk.add(
          "Laba periode ini berubah dari laba ${formatRupiah(previousLaba)} pada periode sebelumnya menjadi rugi ${formatRupiah(currentLaba)} pada periode ini. Hal ini menunjukkan penurunan kinerja sebesar ${formatRupiah(selisih)}.",
        );
      } else if (selisih > 0) {
        calk.add(
          "Laba periode ini meningkat sebesar ${formatRupiah(selisih)} atau $persenText dibandingkan periode sebelumnya.",
        );
      } else if (selisih < 0) {
        calk.add(
          "Laba periode ini menurun sebesar ${formatRupiah(selisih)} atau $persenText dibandingkan periode sebelumnya.",
        );
      } else {
        calk.add(
          "Laba periode ini tidak mengalami perubahan dibandingkan periode sebelumnya.",
        );
      }

      if (currentLaba < 0) {
        calk.add(
          "Usaha masih berada dalam kondisi rugi pada periode ini sehingga perlu dilakukan evaluasi terhadap pendapatan dan beban.",
        );
      }
    }

    if (pendapatan > 0) {
      calk.add(
        "Usaha telah mencatat pendapatan sebesar ${formatRupiah(pendapatan)} pada periode ini sehingga aktivitas operasional berjalan.",
      );
    } else {
      calk.add("Pada periode ini belum terdapat pendapatan yang tercatat.");
    }

    if (totalBeban > pendapatan && pendapatan > 0) {
      calk.add(
        "Beban usaha sebesar ${formatRupiah(totalBeban)} lebih besar daripada pendapatan sehingga perlu dilakukan evaluasi terhadap pengeluaran.",
      );
    } else if (totalBeban > 0) {
      calk.add(
        "Beban usaha sebesar ${formatRupiah(totalBeban)} telah tercatat dan menjadi bagian dari perhitungan laba rugi periode berjalan.",
      );
    }

    if (totalAset > 0) {
      calk.add(
        "Aset usaha sebesar ${formatRupiah(totalAset)} masih tersedia dan dapat digunakan untuk mendukung kegiatan operasional berikutnya.",
      );
    } else {
      calk.add("Pada periode ini aset usaha belum tercatat atau bernilai nol.");
    }

    if (piutang > 0) {
      calk.add(
        "Piutang usaha sebesar ${formatRupiah(piutang)} tercatat sebagai aset karena merupakan hak usaha yang masih harus diterima dari pelanggan.",
      );
    }

    if (liabilitas > 0) {
      calk.add(
        "Liabilitas usaha sebesar ${formatRupiah(liabilitas)} tercatat sebagai kewajiban usaha, termasuk utang usaha dan utang pajak UMKM.",
      );
    }

    calk.add(
      "Laporan ini disusun berdasarkan data transaksi yang tercatat pada aplikasi dan disajikan dengan pendekatan SAK EMKM.",
    );

    return calk;
  }
}
