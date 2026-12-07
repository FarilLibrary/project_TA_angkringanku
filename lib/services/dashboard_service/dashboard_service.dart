import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DashboardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  Map<String, double> _emptySummary() {
    return {
      'income': 0,
      'expense': 0,
      'profit': 0,
      'modal': 0,
      'piutang': 0,
      'utang': 0,
      'pelunasanPiutang': 0,
      'pelunasanUtang': 0,
    };
  }

  // =========================
  // 🔥 SUMMARY HARI INI
  // =========================
  Stream<Map<String, double>> getTodaySummary() {
    final currentUid = uid;

    if (currentUid == null) {
      return Stream.value(_emptySummary());
    }

    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));

    return _firestore
        .collection('transactions')
        .where('uid', isEqualTo: currentUid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((snapshot) {
          double income = 0;
          double expense = 0;
          double modal = 0;
          double piutang = 0;
          double utang = 0;
          double pelunasanPiutang = 0;
          double pelunasanUtang = 0;

          for (var doc in snapshot.docs) {
            final data = doc.data();

            final type = (data['type'] ?? '').toString();
            final total = _toDouble(data['total']);

            if (type == 'income') {
              income += total;
            } else if (type == 'expense') {
              expense += total;
            } else if (type == 'modal') {
              modal += total;
            } else if (type == 'piutang') {
              piutang += total;
            } else if (type == 'utang') {
              utang += total;
            } else if (type == 'pelunasan_piutang') {
              pelunasanPiutang += total;
            } else if (type == 'pelunasan_utang') {
              pelunasanUtang += total;
            }
          }

          return {
            // Untuk dashboard laba rugi
            'income': income,
            'expense': expense,
            'profit': income - expense,

            // Data tambahan, tidak masuk laba rugi
            'modal': modal,
            'piutang': piutang,
            'utang': utang,
            'pelunasanPiutang': pelunasanPiutang,
            'pelunasanUtang': pelunasanUtang,
          };
        });
  }

  // =========================
  // 🔥 SUMMARY BULAN INI
  // =========================
  Stream<Map<String, double>> getMonthlySummary() {
    final currentUid = uid;

    if (currentUid == null) {
      return Stream.value(_emptySummary());
    }

    final now = DateTime.now();

    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);

    return _firestore
        .collection('transactions')
        .where('uid', isEqualTo: currentUid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((snapshot) {
          double income = 0;
          double expense = 0;
          double modal = 0;
          double piutang = 0;
          double utang = 0;
          double pelunasanPiutang = 0;
          double pelunasanUtang = 0;

          for (var doc in snapshot.docs) {
            final data = doc.data();

            final type = (data['type'] ?? '').toString();
            final total = _toDouble(data['total']);

            if (type == 'income') {
              income += total;
            } else if (type == 'expense') {
              expense += total;
            } else if (type == 'modal') {
              modal += total;
            } else if (type == 'piutang') {
              piutang += total;
            } else if (type == 'utang') {
              utang += total;
            } else if (type == 'pelunasan_piutang') {
              pelunasanPiutang += total;
            } else if (type == 'pelunasan_utang') {
              pelunasanUtang += total;
            }
          }

          return {
            // Untuk dashboard laba rugi
            'income': income,
            'expense': expense,
            'profit': income - expense,

            // Data tambahan, tidak masuk laba rugi
            'modal': modal,
            'piutang': piutang,
            'utang': utang,
            'pelunasanPiutang': pelunasanPiutang,
            'pelunasanUtang': pelunasanUtang,
          };
        });
  }

  // =========================
  // 🔥 TRANSAKSI TERBARU
  // =========================
  Stream<QuerySnapshot> getRecentTransactions() {
    final currentUid = uid;

    if (currentUid == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('transactions')
        .where('uid', isEqualTo: currentUid)
        .orderBy('createdAt', descending: true)
        .limit(5)
        .snapshots();
  }
}
