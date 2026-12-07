import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // =========================
  // CEK USERNAME UNIK
  // =========================
  Future<bool> isUsernameAvailable(String username) async {
    final result = await _firestore
        .collection('users')
        .where('namaUser', isEqualTo: username)
        .limit(1)
        .get();

    return result.docs.isEmpty;
  }

  // =========================
  // CEK NAMA USAHA UNIK
  // =========================
  Future<bool> isUsahaAvailable(String usaha) async {
    final result = await _firestore
        .collection('users')
        .where('namaUsaha', isEqualTo: usaha)
        .limit(1)
        .get();

    return result.docs.isEmpty;
  }

  // =========================
  // CEK EMAIL UNIK
  // =========================
  Future<bool> isEmailAvailable(String email) async {
    final result = await _firestore
        .collection('users')
        .where('email', isEqualTo: email.trim())
        .limit(1)
        .get();

    return result.docs.isEmpty;
  }

  // =========================
  // REGISTER
  // =========================
  Future<User?> register({
    required String namaUser,
    required String namaUsaha,
    required String email,
    required String password,
  }) async {
    try {
      final usernameAvailable = await isUsernameAvailable(namaUser);
      if (!usernameAvailable) {
        throw Exception("Username sudah digunakan");
      }

      final usahaAvailable = await isUsahaAvailable(namaUsaha);
      if (!usahaAvailable) {
        throw Exception("Nama usaha sudah digunakan");
      }

      // Cleanup akun orphan (ada di Auth tapi tidak ada di Firestore)
      await cleanupOrphanAccount(email);

      final emailAvailable = await isEmailAvailable(email);
      if (!emailAvailable) {
        throw Exception("Email sudah digunakan");
      }

      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = result.user;

      if (user != null) {
        await _firestore.collection('users').doc(user.uid).set({
          'namaUser': namaUser,
          'namaUsaha': namaUsaha,
          'email': email,
          'noHP': '',
          'alamat': '',
          'photoUrl': '',
          'emailVerified': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        await user.sendEmailVerification();
        await user.reload();
      }

      return user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_registerErrorMessage(e.code));
    } on FirebaseException catch (_) {
      throw Exception(
        "Terjadi kesalahan pada layanan database. Silakan coba lagi.",
      );
    } catch (e) {
      final message = e.toString().replaceAll("Exception:", "").trim();

      if (message.isEmpty) {
        throw Exception("Pendaftaran gagal. Silakan coba lagi.");
      }

      throw Exception(message);
    }
  }

  String _registerErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return "Email sudah digunakan";
      case 'weak-password':
        return "Kata sandi terlalu lemah. Gunakan minimal 6 karakter.";
      case 'invalid-email':
        return "Format email tidak valid";
      case 'operation-not-allowed':
        return "Pendaftaran dengan email dan kata sandi belum diaktifkan.";
      case 'network-request-failed':
        return "Koneksi internet bermasalah. Periksa jaringan kamu.";
      case 'too-many-requests':
        return "Terlalu banyak percobaan. Silakan coba beberapa saat lagi.";
      default:
        return "Pendaftaran gagal. Silakan coba lagi.";
    }
  }

  // =========================
  // LOGIN HYBRID
  // =========================
  Future<User?> login(String input, String password) async {
    try {
      String email = input.trim();

      if (!input.contains("@")) {
        final result = await _firestore
            .collection('users')
            .where('namaUser', isEqualTo: input.trim())
            .limit(1)
            .get();

        if (result.docs.isEmpty) {
          throw Exception("Username tidak ditemukan");
        }

        final data = result.docs.first.data();
        email = (data['email'] ?? '').toString();

        if (email.isEmpty) {
          throw Exception("Email akun tidak ditemukan");
        }
      }

      final loginResult = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      await loginResult.user?.reload();

      final user = _auth.currentUser;

      if (user == null) {
        throw Exception("Login gagal. Silakan coba lagi.");
      }

      if (!user.emailVerified) {
        await _auth.signOut();
        throw Exception("Email belum diverifikasi. Silakan cek email kamu.");
      }

      return user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_loginErrorMessage(e.code));
    } on FirebaseException catch (_) {
      throw Exception(
        "Terjadi kesalahan pada layanan database. Silakan coba lagi.",
      );
    } catch (e) {
      final message = e.toString().replaceAll("Exception:", "").trim();

      if (message.isEmpty) {
        throw Exception("Login gagal. Silakan coba lagi.");
      }

      throw Exception(message);
    }
  }

  String _loginErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return "Akun tidak ditemukan";
      case 'wrong-password':
        return "Kata sandi yang dimasukkan salah";
      case 'invalid-email':
        return "Format email tidak valid";
      case 'invalid-credential':
        return "Email, username, atau kata sandi tidak sesuai";
      case 'user-disabled':
        return "Akun ini telah dinonaktifkan";
      case 'too-many-requests':
        return "Terlalu banyak percobaan login. Silakan coba beberapa saat lagi.";
      case 'network-request-failed':
        return "Koneksi internet bermasalah. Periksa jaringan kamu.";
      default:
        return "Login gagal. Periksa kembali email, username, atau kata sandi kamu.";
    }
  }

  // =========================
  // GET USER DATA
  // =========================
  Future<Map<String, dynamic>?> getUserData() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    final doc = await _firestore.collection('users').doc(user.uid).get();

    return doc.data();
  }

  // =========================
  // LOGOUT
  // =========================
  Future<void> logout() async {
    await _auth.signOut();
  }

  // =========================
  // RESEND EMAIL
  // =========================
  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User tidak ditemukan");
    }

    await user.reload();

    if (user.emailVerified) {
      throw Exception("Email sudah diverifikasi");
    }

    await user.sendEmailVerification();
  }

  // =========================
  // REFRESH VERIFICATION STATUS
  // =========================
  Future<bool> refreshVerificationStatus() async {
    final user = _auth.currentUser;

    if (user == null) return false;

    await user.reload();

    if (user.emailVerified) {
      await _firestore.collection('users').doc(user.uid).update({
        'emailVerified': true,
      });

      return true;
    }

    return false;
  }

  // =========================
  // DELETE UNVERIFIED ACCOUNT
  // =========================
  Future<void> deleteUnverifiedAccount() async {
    final user = _auth.currentUser;

    if (user == null) return;
    if (user.emailVerified) return;

    try {
      await _firestore.collection('users').doc(user.uid).delete();
    } catch (_) {}

    try {
      await user.delete();
    } catch (_) {}

    await _auth.signOut();
  }

  // =========================
  // CLEANUP ORPHAN ACCOUNT
  // Menghapus akun di Firestore yang emailnya ada di Firestore
  // tapi sudah tidak ada di Firebase Auth (misal dihapus manual
  // lewat console). Juga menangani kasus akun belum terverifikasi
  // yang masih login.
  // =========================
  Future<void> cleanupOrphanAccount(String email) async {
    try {
      // Cek apakah ada dokumen Firestore dengan email ini
      final firestoreQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.trim())
          .limit(1)
          .get();

      if (firestoreQuery.docs.isEmpty) {
        return;
      }

      final docRef = firestoreQuery.docs.first.reference;
      final docId = firestoreQuery.docs.first.id; // ini adalah uid

      final currentUser = _auth.currentUser;

      if (currentUser != null && currentUser.uid == docId) {
        if (!currentUser.emailVerified) {
          await docRef.delete();
          await currentUser.delete();
          await _auth.signOut();
        }
        return;
      }

      await docRef.delete();
    } catch (_) {}
  }

  // =========================
  // RESET PASSWORD
  // =========================
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw Exception(_resetPasswordErrorMessage(e.code));
    } catch (_) {
      throw Exception(
        "Gagal mengirim link reset kata sandi. Silakan coba lagi.",
      );
    }
  }

  String _resetPasswordErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return "Email tidak terdaftar";
      case 'invalid-email':
        return "Format email tidak valid";
      case 'too-many-requests':
        return "Terlalu banyak permintaan. Silakan coba beberapa saat lagi.";
      case 'network-request-failed':
        return "Koneksi internet bermasalah. Periksa jaringan kamu.";
      default:
        return "Gagal mengirim link reset kata sandi. Silakan coba lagi.";
    }
  }
}
