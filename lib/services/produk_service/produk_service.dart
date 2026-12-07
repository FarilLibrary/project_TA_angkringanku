import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProdukService {
  final CollectionReference produk = FirebaseFirestore.instance.collection(
    'produk',
  );

  // ==============================
  // 🔥 TAMBAH PRODUK
  // ==============================
  Future<void> tambahProduk({
    required String nama,
    required int harga,
    required String kategori,
    int? stok,
    String? satuan,
    String? imageUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("User belum login");
    }

    await produk.add({
      'uid': user.uid,
      'nama': nama,
      'harga': harga,
      'kategori': kategori,
      'stok': stok ?? 0,
      'satuan': satuan ?? 'pcs',
      'imageUrl': imageUrl ?? '',
      'sold': 0,
      'createdAt': Timestamp.now(), // ✅ FIX DISINI
    });
  }

  // ==============================
  // 🔥 GET PRODUK (PER USER)
  // ==============================
  Stream<QuerySnapshot> getProduk() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("User belum login");
    }

    return produk
        .where('uid', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true) // ✅ sama
        .snapshots();
  }

  // ==============================
  // 🔥 DELETE PRODUK
  // ==============================
  Future<void> hapusProduk(String id) async {
    await produk.doc(id).delete();
  }
}
