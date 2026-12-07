// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'dart:convert';
import 'dart:io';

import 'package:aplikasi_akuntansi_angkringan/screens/login_register/login_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../theme/app_colors.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool isUploadingPhoto = false;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    final currentUid = uid;

    if (currentUid == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: emptyMessage(
            icon: Icons.person_off_rounded,
            title: "User belum login",
            subtitle: "Silakan login ulang untuk membuka halaman akun.",
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(currentUid)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: emptyMessage(
                  icon: Icons.error_outline_rounded,
                  title: "Data akun gagal dimuat",
                  subtitle: "Periksa koneksi internet lalu coba kembali.",
                ),
              );
            }

            final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

            final namaUsaha = (data['namaUsaha'] ?? '-').toString();
            final namaUser = (data['namaUser'] ?? '-').toString();
            final email = (data['email'] ?? '-').toString();
            final noHP = (data['noHP'] ?? '').toString();
            final alamat = (data['alamat'] ?? '').toString();
            final photoUrl = (data['photoUrl'] ?? '').toString();

            return LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth > 620
                    ? 620.0
                    : constraints.maxWidth;

                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: maxWidth,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          pageHeader(),
                          const SizedBox(height: 16),

                          profileCard(
                            namaUsaha: namaUsaha,
                            namaUser: namaUser,
                            email: email,
                            photoUrl: photoUrl,
                          ),

                          const SizedBox(height: 18),

                          sectionTitle(
                            title: "Informasi Usaha",
                            subtitle:
                                "Data ini digunakan untuk identitas usaha pada invoice dan laporan.",
                          ),
                          const SizedBox(height: 10),
                          infoCard(
                            children: [
                              infoTile(
                                icon: Icons.storefront_rounded,
                                iconColor: AppColors.primaryBlue,
                                bgColor: AppColors.lightBlue,
                                title: "Nama Usaha",
                                subtitle: namaUsaha,
                              ),
                              divider(),
                              infoTile(
                                icon: Icons.person_rounded,
                                iconColor: Colors.indigo,
                                bgColor: Colors.indigo.withOpacity(0.10),
                                title: "Nama Pengguna",
                                subtitle: namaUser,
                              ),
                              divider(),
                              infoTile(
                                icon: Icons.email_rounded,
                                iconColor: Colors.orange,
                                bgColor: Colors.orange.withOpacity(0.10),
                                title: "Email",
                                subtitle: email,
                              ),
                              divider(),
                              infoTile(
                                icon: Icons.phone_rounded,
                                iconColor: AppColors.success,
                                bgColor: AppColors.success.withOpacity(0.10),
                                title: "No HP",
                                subtitle: noHP.isEmpty ? "Belum diisi" : noHP,
                              ),
                              divider(),
                              infoTile(
                                icon: Icons.location_on_rounded,
                                iconColor: Colors.purple,
                                bgColor: Colors.purple.withOpacity(0.10),
                                title: "Alamat",
                                subtitle: alamat.isEmpty
                                    ? "Belum diisi"
                                    : alamat,
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          sectionTitle(
                            title: "Pengaturan Akun",
                            subtitle:
                                "Kelola data usaha dan keamanan akun aplikasi.",
                          ),
                          const SizedBox(height: 10),
                          infoCard(
                            children: [
                              actionTile(
                                icon: Icons.edit_rounded,
                                title: "Edit Profil Usaha",
                                subtitle:
                                    "Ubah nama usaha, nomor HP, dan alamat.",
                                color: AppColors.primaryBlue,
                                onTap: () => showEditProfileSheet(data),
                              ),
                              divider(),
                              actionTile(
                                icon: Icons.lock_rounded,
                                title: "Ganti Password",
                                subtitle:
                                    "Perbarui password akun untuk keamanan.",
                                color: Colors.deepPurple,
                                onTap: showChangePasswordSheet,
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          sectionTitle(
                            title: "Lainnya",
                            subtitle: "Keluar dari akun yang sedang digunakan.",
                          ),
                          const SizedBox(height: 10),
                          infoCard(
                            children: [
                              actionTile(
                                icon: Icons.logout_rounded,
                                title: "Logout",
                                subtitle: "Keluar dari aplikasi.",
                                color: AppColors.danger,
                                onTap: showLogoutDialog,
                                showArrow: false,
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          Center(
                            child: Text(
                              "AngkringanKu v1.0.2",
                              style: TextStyle(
                                color: AppColors.textGrey.withOpacity(0.75),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget pageHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Akun",
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.w900,
              fontSize: 28,
            ),
          ),
          SizedBox(height: 6),
          Text(
            "Kelola identitas usaha, kontak, foto profil, dan keamanan akun.",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget profileCard({
    required String namaUsaha,
    required String namaUser,
    required String email,
    required String photoUrl,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.20),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: isUploadingPhoto ? null : pickAndUploadProfileImage,
            child: Stack(
              children: [
                Container(
                  width: 74,
                  height: 74,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    backgroundColor: AppColors.lightBlue,
                    backgroundImage: photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl.isEmpty
                        ? const Icon(
                            Icons.storefront_rounded,
                            color: AppColors.primaryBlue,
                            size: 32,
                          )
                        : null,
                  ),
                ),
                Positioned(
                  right: 1,
                  bottom: 2,
                  child: Container(
                    width: 25,
                    height: 25,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: isUploadingPhoto
                        ? const Padding(
                            padding: EdgeInsets.all(6),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryBlue,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_rounded,
                            color: AppColors.primaryBlue,
                            size: 15,
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  namaUsaha,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  namaUser,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    "Profil Usaha",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle({required String title, required String subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textGrey,
            fontSize: 12,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget infoCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget infoTile({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          tileIcon(icon: icon, color: iconColor, bgColor: bgColor),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: title == "Alamat" ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13.5,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool showArrow = true,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        child: Row(
          children: [
            tileIcon(
              icon: icon,
              color: color,
              bgColor: color.withOpacity(0.10),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: title == "Logout" ? color : AppColors.textDark,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 11.5,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            if (showArrow)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textLight,
              ),
          ],
        ),
      ),
    );
  }

  Widget tileIcon({
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color, size: 21),
    );
  }

  Widget divider() {
    return const Padding(
      padding: EdgeInsets.only(left: 65, right: 14),
      child: Divider(height: 1, color: AppColors.border),
    );
  }

  Widget emptyMessage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primaryBlue, size: 42),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showEditProfileSheet(Map<String, dynamic> data) {
    final namaController = TextEditingController(
      text: (data['namaUsaha'] ?? '').toString(),
    );
    final hpController = TextEditingController(
      text: (data['noHP'] ?? '').toString(),
    );
    final alamatController = TextEditingController(
      text: (data['alamat'] ?? '').toString(),
    );

    String? namaUsahaError;

    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  MediaQuery.of(context).padding.bottom + 16,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sheetHandle(),
                        const SizedBox(height: 16),

                        sheetTitle(
                          icon: Icons.edit_rounded,
                          title: "Edit Profil Usaha",
                          subtitle:
                              "Perbarui informasi usaha yang digunakan pada invoice dan laporan.",
                        ),

                        const SizedBox(height: 16),

                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            inputField(
                              controller: namaController,
                              label: "Nama Usaha",
                              hint: "Masukkan nama usaha",
                              icon: Icons.storefront_rounded,
                              errorText: namaUsahaError,
                              onChanged: (_) {
                                if (namaUsahaError != null) {
                                  setModalState(() => namaUsahaError = null);
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),

                        inputField(
                          controller: hpController,
                          label: "No HP",
                          hint: "Contoh: 081234567890",
                          icon: Icons.phone_rounded,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+\-\s]'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),

                        inputField(
                          controller: alamatController,
                          label: "Alamat",
                          hint: "Masukkan alamat usaha",
                          icon: Icons.location_on_rounded,
                          maxLines: 3,
                        ),

                        const SizedBox(height: 18),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSaving
                                    ? null
                                    : () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textGrey,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text(
                                  "Batal",
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: isSaving
                                    ? null
                                    : () async {
                                        if (namaController.text
                                            .trim()
                                            .isEmpty) {
                                          showSnackBar(
                                            "Nama usaha tidak boleh kosong.",
                                          );
                                          return;
                                        }

                                        setModalState(() {
                                          isSaving = true;
                                          namaUsahaError = null;
                                        });

                                        try {
                                          final currentUid = FirebaseAuth
                                              .instance
                                              .currentUser!
                                              .uid;
                                          final namaBaru = namaController.text
                                              .trim();

                                          // Cek apakah nama usaha sudah dipakai user lain
                                          final existing =
                                              await FirebaseFirestore.instance
                                                  .collection('users')
                                                  .where(
                                                    'namaUsaha',
                                                    isEqualTo: namaBaru,
                                                  )
                                                  .get();

                                          final sudahAda = existing.docs.any(
                                            (doc) => doc.id != currentUid,
                                          );

                                          if (sudahAda) {
                                            setModalState(() {
                                              namaUsahaError =
                                                  "Nama usaha ini sudah digunakan pengguna lain.";
                                              isSaving = false;
                                            });
                                            return;
                                          }

                                          await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(currentUid)
                                              .update({
                                                'namaUsaha': namaBaru,
                                                'noHP': hpController.text
                                                    .trim(),
                                                'alamat': alamatController.text
                                                    .trim(),
                                              });

                                          if (!mounted) return;
                                          Navigator.pop(context);
                                          showSnackBar(
                                            "Profil usaha berhasil diperbarui.",
                                          );
                                        } catch (_) {
                                          showSnackBar(
                                            "Profil gagal diperbarui. Coba lagi nanti.",
                                          );
                                        } finally {
                                          if (mounted) {
                                            setModalState(() {
                                              isSaving = false;
                                            });
                                          }
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: isSaving
                                    ? const SizedBox(
                                        width: 21,
                                        height: 21,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.3,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        "Simpan",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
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
          },
        );
      },
    );
  }

  void showChangePasswordSheet() {
    final oldPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();

    bool isSaving = false;
    bool showOld = false;
    bool showNew = false;
    bool showConfirm = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  MediaQuery.of(context).padding.bottom + 16,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sheetHandle(),
                        const SizedBox(height: 16),

                        sheetTitle(
                          icon: Icons.lock_rounded,
                          title: "Ganti Password",
                          subtitle:
                              "Masukkan password lama dan password baru untuk memperbarui keamanan akun.",
                        ),

                        const SizedBox(height: 16),

                        inputField(
                          controller: oldPassController,
                          label: "Password Lama",
                          hint: "Masukkan password lama",
                          icon: Icons.lock_outline_rounded,
                          obscureText: !showOld,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setModalState(() {
                                showOld = !showOld;
                              });
                            },
                            icon: Icon(
                              showOld
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: AppColors.textGrey,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: 11),

                        inputField(
                          controller: newPassController,
                          label: "Password Baru",
                          hint: "Minimal 6 karakter",
                          icon: Icons.lock_rounded,
                          obscureText: !showNew,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setModalState(() {
                                showNew = !showNew;
                              });
                            },
                            icon: Icon(
                              showNew
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: AppColors.textGrey,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: 11),

                        inputField(
                          controller: confirmPassController,
                          label: "Konfirmasi Password",
                          hint: "Ulangi password baru",
                          icon: Icons.verified_user_rounded,
                          obscureText: !showConfirm,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setModalState(() {
                                showConfirm = !showConfirm;
                              });
                            },
                            icon: Icon(
                              showConfirm
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: AppColors.textGrey,
                              size: 20,
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        warningBox(
                          "Setelah password berhasil diubah, Anda akan diminta login ulang.",
                        ),

                        const SizedBox(height: 18),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSaving
                                    ? null
                                    : () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textGrey,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text(
                                  "Batal",
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: isSaving
                                    ? null
                                    : () async {
                                        final oldPass = oldPassController.text
                                            .trim();
                                        final newPass = newPassController.text
                                            .trim();
                                        final confirm = confirmPassController
                                            .text
                                            .trim();

                                        if (oldPass.isEmpty ||
                                            newPass.isEmpty ||
                                            confirm.isEmpty) {
                                          showSnackBar(
                                            "Semua field password harus diisi.",
                                          );
                                          return;
                                        }

                                        if (newPass.length < 6) {
                                          showSnackBar(
                                            "Password baru minimal 6 karakter.",
                                          );
                                          return;
                                        }

                                        if (newPass != confirm) {
                                          _showAlertDialog(
                                            icon: Icons.lock_open_rounded,
                                            iconColor: AppColors.danger,
                                            title: "Konfirmasi Tidak Cocok",
                                            message:
                                                "Password baru dan konfirmasi password tidak sama. Periksa kembali.",
                                            buttonText: "Oke, Perbaiki",
                                            buttonColor: AppColors.danger,
                                          );
                                          return;
                                        }

                                        setModalState(() {
                                          isSaving = true;
                                        });

                                        try {
                                          final user = FirebaseAuth
                                              .instance
                                              .currentUser!;

                                          final cred =
                                              EmailAuthProvider.credential(
                                                email: user.email!,
                                                password: oldPass,
                                              );

                                          await user
                                              .reauthenticateWithCredential(
                                                cred,
                                              );
                                          await user.updatePassword(newPass);

                                          await FirebaseAuth.instance.signOut();

                                          if (!mounted) return;

                                          Navigator.pop(context);
                                          showSnackBar(
                                            "Password berhasil diubah. Silakan login ulang.",
                                          );

                                          Navigator.pushAndRemoveUntil(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => const LoginPage(),
                                            ),
                                            (route) => false,
                                          );
                                        } on FirebaseAuthException catch (e) {
                                          final isWrongPass =
                                              e.code == 'wrong-password' ||
                                              e.code == 'invalid-credential';
                                          _showAlertDialog(
                                            icon: isWrongPass
                                                ? Icons.lock_outline_rounded
                                                : Icons.error_outline_rounded,
                                            iconColor: AppColors.danger,
                                            title: isWrongPass
                                                ? "Password Lama Salah"
                                                : "Gagal Mengubah Password",
                                            message: firebasePasswordMessage(
                                              e.code,
                                            ),
                                            buttonText: "Oke, Perbaiki",
                                            buttonColor: AppColors.danger,
                                          );
                                        } catch (_) {
                                          showSnackBar(
                                            "Password gagal diubah. Coba lagi nanti.",
                                          );
                                        } finally {
                                          if (mounted) {
                                            setModalState(() {
                                              isSaving = false;
                                            });
                                          }
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: isSaving
                                    ? const SizedBox(
                                        width: 21,
                                        height: 21,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.3,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        "Simpan",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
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
          },
        );
      },
    );
  }

  Widget sheetHandle() {
    return Center(
      child: Container(
        width: 46,
        height: 5,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }

  Widget sheetTitle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: AppColors.primaryBlue, size: 22),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    bool obscureText = false,
    Widget? suffixIcon,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: obscureText ? 1 : maxLines,
      obscureText: obscureText,
      onChanged: onChanged,
      style: const TextStyle(
        color: AppColors.textDark,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20, color: AppColors.textGrey),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppColors.inputFill,
        labelStyle: const TextStyle(color: AppColors.textGrey, fontSize: 13),
        hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: AppColors.primaryBlue,
            width: 1.1,
          ),
        ),
        // Tambahkan setelah focusedBorder:
        errorText: errorText,
        errorStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.1),
        ),
      ),
    );
  }

  Widget warningBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.10),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.warning.withOpacity(0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.warning,
                fontWeight: FontWeight.w700,
                fontSize: 11.7,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> pickAndUploadProfileImage() async {
    if (isUploadingPhoto) return;

    final picker = ImagePicker();

    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
    );

    if (picked == null) return;

    setState(() {
      isUploadingPhoto = true;
    });

    try {
      final file = File(picked.path);

      const cloudName = "dfcumpugp";
      const preset = "profile_upload";

      final url = Uri.parse(
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      );

      final request = http.MultipartRequest("POST", url);
      request.fields['upload_preset'] = preset;
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      final response = await request.send();

      if (response.statusCode == 200) {
        final res = await response.stream.bytesToString();
        final data = jsonDecode(res);
        final imageUrl = data['secure_url'];

        await FirebaseFirestore.instance
            .collection('users')
            .doc(FirebaseAuth.instance.currentUser!.uid)
            .update({'photoUrl': imageUrl});

        showSnackBar("Foto profil berhasil diubah.");
      } else {
        showSnackBar("Upload foto gagal. Coba lagi nanti.");
      }
    } catch (_) {
      showSnackBar("Upload foto gagal. Coba lagi nanti.");
    } finally {
      if (mounted) {
        setState(() {
          isUploadingPhoto = false;
        });
      }
    }
  }

  void showLogoutDialog() {
    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.10),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: AppColors.danger,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Keluar dari Akun?",
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Anda akan keluar dari akun saat ini dan kembali ke halaman login.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textGrey,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "Batal",
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();

                            if (!mounted) return;

                            Navigator.pop(context);

                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginPage(),
                              ),
                              (route) => false,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "Logout",
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String firebasePasswordMessage(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return "Password lama salah.";
      case 'weak-password':
        return "Password baru terlalu lemah.";
      case 'requires-recent-login':
        return "Sesi login sudah terlalu lama. Silakan login ulang.";
      case 'network-request-failed':
        return "Koneksi internet bermasalah.";
      default:
        return "Password gagal diubah. Periksa kembali data yang dimasukkan.";
    }
  }

  void showSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  void _showAlertDialog({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required String buttonText,
    required Color buttonColor,
  }) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 32),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      buttonText,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
