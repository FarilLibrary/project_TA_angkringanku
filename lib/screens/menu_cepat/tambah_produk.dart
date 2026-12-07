// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../../services/produk_service/produk_service.dart';
import '../../theme/app_colors.dart';

class TambahProdukPage extends StatefulWidget {
  const TambahProdukPage({super.key});

  @override
  State<TambahProdukPage> createState() => _TambahProdukPageState();
}

class _TambahProdukPageState extends State<TambahProdukPage> {
  final namaController = TextEditingController();
  final hargaController = TextEditingController();
  final stokController = TextEditingController(text: "1");

  final ProdukService service = ProdukService();

  String selectedKategori = "Makanan";
  String selectedSatuan = "pcs";

  File? imageFile;
  final picker = ImagePicker();

  bool isSaving = false;

  final List<String> kategoriList = const [
    "Makanan",
    "Minuman",
    "Sate",
    "Lainnya",
  ];

  final List<String> satuanList = const ["pcs", "bungkus", "gelas"];

  @override
  void dispose() {
    namaController.dispose();
    hargaController.dispose();
    stokController.dispose();
    super.dispose();
  }

  int parseRupiah(String value) {
    return int.tryParse(value.replaceAll('.', '').trim()) ?? 0;
  }

  Future<void> pickImage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        imageFile = File(picked.path);
      });
    }
  }

  Future<String?> uploadToCloudinary(File file) async {
    const cloudName = "dfcumpugp";
    const preset = "produk_upload";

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
      return data['secure_url'];
    }

    return null;
  }

  Future<void> simpanProduk() async {
    if (isSaving) return;

    final nama = namaController.text.trim();
    final harga = parseRupiah(hargaController.text);
    final stok = int.tryParse(stokController.text.trim()) ?? 0;

    if (nama.isEmpty) {
      showSnackBar("Nama produk tidak boleh kosong.");
      return;
    }

    if (harga <= 0) {
      showSnackBar("Harga produk harus lebih dari 0.");
      return;
    }

    if (stok < 0) {
      showSnackBar("Stok produk tidak boleh kurang dari 0.");
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      String? imageUrl;

      if (imageFile != null) {
        imageUrl = await uploadToCloudinary(imageFile!);
      }

      await service.tambahProduk(
        nama: nama,
        harga: harga,
        kategori: selectedKategori,
        stok: stok,
        satuan: selectedSatuan,
        imageUrl: imageUrl,
      );

      if (!mounted) return;

      showSnackBar("Produk berhasil ditambahkan.");
      Navigator.pop(context);
    } catch (e) {
      showSnackBar("Produk gagal disimpan. Coba lagi nanti.");
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          "Tambah Produk",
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
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    headerCard(),
                    const SizedBox(height: 14),

                    formCard(
                      title: "Foto & Identitas Produk",
                      icon: Icons.fastfood_rounded,
                      child: Column(
                        children: [
                          imagePickerBox(),
                          const SizedBox(height: 16),

                          inputField(
                            controller: namaController,
                            label: "Nama Produk",
                            hint: "Contoh: Es Teh, Sate Telur",
                            icon: Icons.drive_file_rename_outline_rounded,
                          ),

                          const SizedBox(height: 14),

                          sectionLabel("Kategori Produk"),
                          const SizedBox(height: 9),

                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: kategoriList
                                .map((e) => kategoriChip(e))
                                .toList(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    formCard(
                      title: "Harga Jual",
                      icon: Icons.payments_rounded,
                      child: inputField(
                        controller: hargaController,
                        label: "Harga Jual",
                        hint: "Contoh: 5.000",
                        icon: Icons.payments_rounded,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          RupiahInputFormatter(),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    formCard(
                      title: "Stok Produk",
                      icon: Icons.inventory_2_rounded,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final isSmall = box.maxWidth < 340;

                          if (isSmall) {
                            return Column(
                              children: [
                                inputField(
                                  controller: stokController,
                                  label: "Jumlah Stok",
                                  hint: "1",
                                  icon: Icons.numbers_rounded,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                ),
                                const SizedBox(height: 10),
                                satuanDropdown(),
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: inputField(
                                  controller: stokController,
                                  label: "Jumlah Stok",
                                  hint: "1",
                                  icon: Icons.numbers_rounded,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: satuanDropdown()),
                            ],
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 20),

                    saveButton(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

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
          Icon(Icons.add_business_rounded, color: Colors.white, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Tambah Produk Baru",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  "Lengkapi data produk untuk ditampilkan di kasir",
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

  Widget formCard({
    required String title,
    required IconData icon,
    required Widget child,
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
          Row(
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
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget imagePickerBox() {
    return Center(
      child: GestureDetector(
        onTap: pickImage,
        child: Stack(
          children: [
            Container(
              width: 118,
              height: 118,
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
              child: imageFile == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: const BoxDecoration(
                            color: AppColors.lightBlue,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: AppColors.primaryBlue,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Tambah Foto",
                          style: TextStyle(
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Opsional",
                          style: TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.file(
                        imageFile!,
                        width: 118,
                        height: 118,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),

            Positioned(
              right: 5,
              bottom: 5,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withOpacity(0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: const TextStyle(
        color: AppColors.textDark,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 19, color: AppColors.textGrey),
        filled: true,
        fillColor: AppColors.inputFill,
        labelStyle: const TextStyle(color: AppColors.textGrey, fontSize: 13),
        hintStyle: const TextStyle(color: AppColors.textLight, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: AppColors.primaryBlue,
            width: 1.1,
          ),
        ),
      ),
    );
  }

  Widget sectionLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textDark,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget kategoriChip(String text) {
    final isActive = selectedKategori == text;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedKategori = text;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryBlue : AppColors.inputFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppColors.primaryBlue : AppColors.border,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isActive ? Colors.white : AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget satuanDropdown() {
    return Container(
      height: 55,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedSatuan,
          isExpanded: true,
          dropdownColor: AppColors.card,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textGrey,
          ),
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          items: satuanList
              .map(
                (e) => DropdownMenuItem(
                  value: e,
                  child: Text(e, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val == null) return;

            setState(() {
              selectedSatuan = val;
            });
          },
        ),
      ),
    );
  }

  Widget saveButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isSaving ? null : simpanProduk,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlue,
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
                "Simpan Produk",
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
      ),
    );
  }
}

class RupiahInputFormatter extends TextInputFormatter {
  String _format(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) return '';

    return digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ".",
    );
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = _format(newValue.text);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
