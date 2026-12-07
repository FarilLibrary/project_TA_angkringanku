// ignore_for_file: unused_local_variable, use_build_context_synchronously, deprecated_member_use

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/login_service/auth_service.dart';
import '../../theme/app_colors.dart';
import 'login_screen.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with TickerProviderStateMixin {
  final AuthService _auth = AuthService();

  final usernameController = TextEditingController();
  final usahaController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final rePasswordController = TextEditingController();

  final focusUsername = FocusNode();
  final focusUsaha = FocusNode();
  final focusEmail = FocusNode();
  final focusPassword = FocusNode();
  final focusRePassword = FocusNode();

  String? usernameError;
  String? usahaError;
  String? emailError;
  String? passwordError;
  String? rePasswordError;

  bool isCheckingUsername = false;
  bool isCheckingUsaha = false;
  bool obscurePassword = true;
  bool obscureRePassword = true;
  bool isLoading = false;

  int passwordStrength = 0;

  Timer? _usernameDebounce;
  Timer? _usahaDebounce;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  late AnimationController _entranceController;
  late List<Animation<Offset>> _slideAnimations;
  late List<Animation<double>> _fadeAnimations;

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _slideAnimations = List.generate(3, (i) {
      return Tween<Offset>(
        begin: const Offset(0, 0.35),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _entranceController,
          curve: Interval(i * 0.15, 0.6 + i * 0.15, curve: Curves.easeOutCubic),
        ),
      );
    });

    _fadeAnimations = List.generate(3, (i) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _entranceController,
          curve: Interval(i * 0.15, 0.6 + i * 0.15, curve: Curves.easeOut),
        ),
      );
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) _entranceController.forward();
      });
    });

    _shakeAnimation = Tween(begin: 0.0, end: 8.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  void triggerShake() {
    _shakeController.forward(from: 0);
  }

  void showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String cleanError(Object e) {
    return e.toString().replaceAll("Exception:", "").trim();
  }

  bool isValidEmail(String email) {
    return RegExp(r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  void checkPasswordStrength(String value) {
    int strength = 0;

    if (value.length >= 6) strength++;
    if (RegExp(r'[A-Z]').hasMatch(value)) strength++;
    if (RegExp(r'[0-9]').hasMatch(value)) strength++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) strength++;

    setState(() {
      passwordStrength = strength;
    });
  }

  Color getStrengthColor() {
    if (passwordStrength <= 1) return AppColors.danger;
    if (passwordStrength == 2) return AppColors.warning;
    if (passwordStrength >= 3) return AppColors.success;
    return AppColors.border;
  }

  String getStrengthText() {
    if (passwordController.text.isEmpty) return "Belum diisi";
    if (passwordStrength <= 1) return "Lemah";
    if (passwordStrength == 2) return "Cukup";
    if (passwordStrength == 3) return "Kuat";
    return "Sangat kuat";
  }

  void checkUsername(String value) {
    _usernameDebounce?.cancel();

    final username = value.trim();

    if (username.isEmpty) {
      setState(() => usernameError = null);
      return;
    }

    _usernameDebounce = Timer(const Duration(milliseconds: 500), () async {
      setState(() => isCheckingUsername = true);

      try {
        final available = await _auth.isUsernameAvailable(username);

        if (!mounted) return;

        setState(() {
          usernameError = available ? null : "Username sudah digunakan";
          isCheckingUsername = false;
        });
      } catch (_) {
        if (!mounted) return;

        setState(() {
          usernameError = "Gagal memeriksa username";
          isCheckingUsername = false;
        });
      }
    });
  }

  void checkUsaha(String value) {
    _usahaDebounce?.cancel();

    final usaha = value.trim();

    if (usaha.isEmpty) {
      setState(() => usahaError = null);
      return;
    }

    _usahaDebounce = Timer(const Duration(milliseconds: 500), () async {
      setState(() => isCheckingUsaha = true);

      try {
        final available = await _auth.isUsahaAvailable(usaha);

        if (!mounted) return;

        setState(() {
          usahaError = available ? null : "Nama usaha sudah digunakan";
          isCheckingUsaha = false;
        });
      } catch (_) {
        if (!mounted) return;

        setState(() {
          usahaError = "Gagal memeriksa nama usaha";
          isCheckingUsaha = false;
        });
      }
    });
  }

  void checkPasswordMatch() {
    if (rePasswordController.text.trim().isEmpty) {
      setState(() => rePasswordError = null);
      return;
    }

    if (passwordController.text.trim() != rePasswordController.text.trim()) {
      setState(() => rePasswordError = "Konfirmasi kata sandi tidak sama");
    } else {
      setState(() => rePasswordError = null);
    }
  }

  bool validateRegisterForm() {
    final username = usernameController.text.trim();
    final usaha = usahaController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final rePassword = rePasswordController.text.trim();

    setState(() {
      usernameError = null;
      usahaError = null;
      emailError = null;
      passwordError = null;
      rePasswordError = null;
    });

    bool isValid = true;

    if (username.isEmpty) {
      usernameError = "Username wajib diisi";
      isValid = false;
    }

    if (usaha.isEmpty) {
      usahaError = "Nama usaha wajib diisi";
      isValid = false;
    }

    if (email.isEmpty) {
      emailError = "Email wajib diisi";
      isValid = false;
    } else if (!isValidEmail(email)) {
      emailError = "Format email tidak valid";
      isValid = false;
    }

    if (password.isEmpty) {
      passwordError = "Kata sandi wajib diisi";
      isValid = false;
    } else if (password.length < 6) {
      passwordError = "Kata sandi minimal 6 karakter";
      isValid = false;
    }

    if (rePassword.isEmpty) {
      rePasswordError = "Konfirmasi kata sandi wajib diisi";
      isValid = false;
    } else if (password != rePassword) {
      rePasswordError = "Konfirmasi kata sandi tidak sama";
      isValid = false;
    }

    if (!isValid) {
      setState(() {});
      triggerShake();
    }

    return isValid;
  }

  Future<void> handleRegister() async {
    FocusScope.of(context).unfocus();

    if (!validateRegisterForm()) return;

    if (usernameError != null ||
        usahaError != null ||
        rePasswordError != null) {
      triggerShake();
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = await _auth.register(
        namaUser: usernameController.text.trim(),
        namaUsaha: usahaController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (user != null && mounted) {
        setState(() => isLoading = false);
        await Future.delayed(const Duration(milliseconds: 200));
        showVerifyDialog();
        return;
      }
    } catch (e) {
      triggerShake();

      final error = cleanError(e);
      final errorLower = error.toLowerCase();

      // Tampilkan error email sebagai field error (di bawah field), bukan snackbar
      if (errorLower.contains("email sudah digunakan") ||
          errorLower.contains("email-already-in-use") ||
          errorLower.contains("email sudah pernah digunakan")) {
        setState(() {
          emailError = "Email sudah pernah dipakai";
          isLoading = false;
        });
        return;
      }

      showMessage(error);
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  void showVerifyDialog() {
    Timer? verifyTimer;
    Timer? resendTimer;

    int countdown = 30;
    int resendCount = 0; // Hitungan sudah kirim ulang berapa kali
    const int maxResend = 3; // Batas maksimal kirim ulang
    bool canResend = false;
    bool isVerified = false;
    bool timerStarted = false;
    bool isSendingEmail = false;
    String? resendSuccessMsg; // Pesan sukses kirim ulang

    void cancelTimers() {
      verifyTimer?.cancel();
      resendTimer?.cancel();
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            void startCountdown() {
              setStateDialog(() {
                countdown = 30;
                canResend = false;
              });

              resendTimer?.cancel();
              resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
                if (!mounted) {
                  timer.cancel();
                  return;
                }
                if (countdown == 0) {
                  setStateDialog(() => canResend = true);
                  timer.cancel();
                } else {
                  setStateDialog(() => countdown--);
                }
              });
            }

            if (!timerStarted) {
              timerStarted = true;

              // Timer cek verifikasi setiap 3 detik
              verifyTimer = Timer.periodic(const Duration(seconds: 3), (
                timer,
              ) async {
                final user = FirebaseAuth.instance.currentUser;
                await user?.reload();
                final updatedUser = FirebaseAuth.instance.currentUser;

                if (updatedUser != null && updatedUser.emailVerified) {
                  timer.cancel();
                  resendTimer?.cancel();

                  setStateDialog(() => isVerified = true);

                  await Future.delayed(const Duration(seconds: 2));

                  if (!mounted) return;

                  Navigator.pop(dialogContext);

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
                  );
                }
              });

              // Mulai countdown pertama
              startCountdown();
            }

            return AlertDialog(
              contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isVerified) ...[
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 52,
                        color: AppColors.success,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      "Email Berhasil Diverifikasi",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      "Akun kamu sudah aktif.\nMengalihkan ke halaman login...",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ] else ...[
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlue.withOpacity(0.22),
                            blurRadius: 18,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.mark_email_unread_rounded,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      "Verifikasi Email",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      "Silakan cek email kamu, lalu klik link verifikasi yang sudah dikirim.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 20),

                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.primaryBlue,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Notif sukses kirim ulang
                    if (resendSuccessMsg != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withOpacity(0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              color: AppColors.success,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                resendSuccessMsg!,
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Info sisa kirim ulang jika sudah pernah kirim
                    if (resendCount > 0 && resendCount < maxResend) ...[
                      Text(
                        "Sisa kirim ulang: ${maxResend - resendCount}x",
                        style: const TextStyle(
                          color: AppColors.textGrey,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        "Catatan: email verifikasi bisa masuk ke folder spam.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontSize: 12.5,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Tombol kirim ulang — jika sudah 3x, tampilkan info ganti email
                    if (resendCount >= maxResend) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.danger.withOpacity(0.30),
                          ),
                        ),
                        child: const Text(
                          "Batas kirim ulang tercapai (3x).\nSilakan tutup dan daftar ulang dengan email lain.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.danger,
                            fontSize: 12.5,
                            height: 1.45,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: (canResend && !isSendingEmail)
                                  ? () async {
                                      setStateDialog(() {
                                        isSendingEmail = true;
                                        resendSuccessMsg = null;
                                      });

                                      try {
                                        final user =
                                            FirebaseAuth.instance.currentUser;

                                        if (user == null) {
                                          throw Exception(
                                            "User tidak ditemukan",
                                          );
                                        }

                                        await user.sendEmailVerification();

                                        setStateDialog(() {
                                          resendCount++;
                                          isSendingEmail = false;
                                          resendSuccessMsg =
                                              "Email verifikasi berhasil dikirim ulang ($resendCount/$maxResend).";
                                        });

                                        // Mulai countdown lagi
                                        startCountdown();
                                      } catch (e) {
                                        setStateDialog(() {
                                          isSendingEmail = false;
                                        });

                                        if (mounted) {
                                          showMessage(
                                            "Gagal kirim ulang email. Coba lagi.",
                                          );
                                        }
                                      }
                                    }
                                  : null,
                              child: isSendingEmail
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primaryBlue,
                                      ),
                                    )
                                  : Text(
                                      canResend
                                          ? "Kirim Ulang"
                                          : "Tunggu ${countdown}s",
                                    ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: TextButton(
                              onPressed: () {
                                cancelTimers();
                                Navigator.pop(dialogContext);
                              },
                              child: const Text("Batal"),
                            ),
                          ),
                        ],
                      ),
                    ],

                    // Selalu tampilkan tombol batal di bawah jika sudah limit
                    if (resendCount >= maxResend)
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () {
                            cancelTimers();
                            Navigator.pop(dialogContext);
                          },
                          child: const Text("Tutup & Daftar Ulang"),
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(cancelTimers);
  }

  Widget _buildBrandHeader() {
    return Column(
      children: [
        Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: const Icon(
            Icons.storefront_rounded,
            size: 44,
            color: AppColors.primaryBlue,
          ),
        ),

        const SizedBox(height: 14),

        const Text(
          "ANGKRINGANKU",
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          "Buat akun untuk mulai mengelola usaha",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.88),
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textDark,
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? error,
    Widget? suffix,
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    FocusNode? focusNode,
    FocusNode? nextFocus,
    Function(String)? onChanged,
    VoidCallback? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(label),

          const SizedBox(height: 8),

          TextField(
            controller: controller,
            obscureText: obscure,
            focusNode: focusNode,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            onChanged: onChanged,
            onSubmitted: (_) {
              if (onSubmitted != null) {
                onSubmitted();
              } else if (nextFocus != null) {
                FocusScope.of(context).requestFocus(nextFocus);
              }
            },
            decoration: InputDecoration(
              hintText: hint,
              errorText: error,
              prefixIcon: Icon(icon),
              suffixIcon: suffix,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordStrength() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(
            4,
            (index) => Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                height: 6,
                decoration: BoxDecoration(
                  color: index < passwordStrength
                      ? getStrengthColor()
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 7),

        Row(
          children: [
            const Text(
              "Kekuatan kata sandi: ",
              style: TextStyle(
                color: AppColors.textGrey,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              getStrengthText(),
              style: TextStyle(
                color: passwordController.text.isEmpty
                    ? AppColors.textLight
                    : getStrengthColor(),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRegisterForm() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Daftar Akun",
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            "Isi data berikut untuk membuat akun dan mengelola usaha angkringan.",
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 24),

          _buildField(
            controller: usernameController,
            label: "Username",
            hint: "Contoh: bosangkringan",
            icon: Icons.person_outline_rounded,
            error: usernameError,
            focusNode: focusUsername,
            nextFocus: focusUsaha,
            onChanged: checkUsername,
            suffix: isCheckingUsername
                ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  )
                : usernameController.text.trim().isNotEmpty &&
                      usernameError == null
                ? const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                  )
                : null,
          ),

          _buildField(
            controller: usahaController,
            label: "Nama Usaha",
            hint: "Contoh: Angkringan Jogja",
            icon: Icons.store_mall_directory_outlined,
            error: usahaError,
            focusNode: focusUsaha,
            nextFocus: focusEmail,
            onChanged: checkUsaha,
            suffix: isCheckingUsaha
                ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  )
                : usahaController.text.trim().isNotEmpty && usahaError == null
                ? const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                  )
                : null,
          ),

          _buildField(
            controller: emailController,
            label: "Email",
            hint: "contoh: bos@angkringan.com",
            icon: Icons.email_outlined,
            error: emailError,
            keyboardType: TextInputType.emailAddress,
            focusNode: focusEmail,
            nextFocus: focusPassword,
            onChanged: (value) {
              if (emailError != null) {
                setState(() {
                  emailError = null;
                });
              }
            },
          ),

          _buildField(
            controller: passwordController,
            label: "Kata Sandi",
            hint: "Minimal 6 karakter",
            icon: Icons.lock_outline_rounded,
            error: passwordError,
            obscure: obscurePassword,
            focusNode: focusPassword,
            nextFocus: focusRePassword,
            onChanged: (value) {
              checkPasswordStrength(value);
              checkPasswordMatch();

              if (passwordError != null) {
                setState(() => passwordError = null);
              }
            },
            suffix: IconButton(
              onPressed: () {
                setState(() {
                  obscurePassword = !obscurePassword;
                });
              },
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),

          _buildPasswordStrength(),

          const SizedBox(height: 16),

          _buildField(
            controller: rePasswordController,
            label: "Konfirmasi Kata Sandi",
            hint: "Ulangi kata sandi",
            icon: Icons.lock_reset_rounded,
            error: rePasswordError,
            obscure: obscureRePassword,
            textInputAction: TextInputAction.done,
            focusNode: focusRePassword,
            onChanged: (_) => checkPasswordMatch(),
            onSubmitted: handleRegister,
            suffix: IconButton(
              onPressed: () {
                setState(() {
                  obscureRePassword = !obscureRePassword;
                });
              },
              icon: Icon(
                obscureRePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),

          const SizedBox(height: 8),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: isLoading ? null : handleRegister,
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.6,
                      ),
                    )
                  : const Text(
                      "Daftar Sekarang",
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 22),

          Row(
            children: [
              Expanded(child: Container(height: 1, color: AppColors.border)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  "atau",
                  style: TextStyle(
                    color: AppColors.textLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(child: Container(height: 1, color: AppColors.border)),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Sudah punya akun? ",
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Text(
                  "Masuk",
                  style: TextStyle(
                    color: AppColors.primaryBlue,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Text(
      "AngkringanKu v1.0.2 • Buatan Faril Rahman 🇮🇩",
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white.withOpacity(0.78),
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  @override
  void dispose() {
    _usernameDebounce?.cancel();
    _usahaDebounce?.cancel();

    _shakeController.dispose();
    _entranceController.dispose();

    usernameController.dispose();
    usahaController.dispose();
    emailController.dispose();
    passwordController.dispose();
    rePasswordController.dispose();

    focusUsername.dispose();
    focusUsaha.dispose();
    focusEmail.dispose();
    focusPassword.dispose();
    focusRePassword.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 40,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const SizedBox(height: 12),

                        SlideTransition(
                          position: _slideAnimations[0],
                          child: FadeTransition(
                            opacity: _fadeAnimations[0],
                            child: _buildBrandHeader(),
                          ),
                        ),

                        SlideTransition(
                          position: _slideAnimations[1],
                          child: FadeTransition(
                            opacity: _fadeAnimations[1],

                            child: AnimatedBuilder(
                              animation: _shakeAnimation,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(_shakeAnimation.value, 0),
                                  child: child,
                                );
                              },
                              child: _buildRegisterForm(),
                            ),
                          ),
                        ),
                        const Spacer(),

                        const SizedBox(height: 20),

                        SlideTransition(
                          position: _slideAnimations[2],
                          child: FadeTransition(
                            opacity: _fadeAnimations[2],
                            child: _buildFooter(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
