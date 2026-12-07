// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'package:aplikasi_akuntansi_angkringan/widgets/login_register_widget/login_widgets.dart';
import 'package:flutter/material.dart';

import '../../services/login_service/auth_service.dart';
import '../../theme/app_colors.dart';
import '../auth/auth_gate.dart';
import 'register_screen.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

// ✅ Ganti SingleTickerProviderStateMixin → TickerProviderStateMixin
class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final AuthService _auth = AuthService();

  final inputController = TextEditingController();
  final passwordController = TextEditingController();

  String? inputError;
  String? passwordError;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  late AnimationController _entranceController;
  late List<Animation<Offset>> _slideAnimations;
  late List<Animation<double>> _fadeAnimations;

  bool isLoading = false;
  bool obscurePassword = true;

  @override
  void initState() {
    super.initState();

    // Entrance animation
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

    // Delay forward agar animasi tidak keburu selesai sebelum halaman tampil
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) _entranceController.forward();
      });
    });

    // Shake animation
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _shakeAnimation = Tween(begin: 0.0, end: 8.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  void triggerShake() {
    _shakeController.forward(from: 0);
  }

  void showForgotPasswordDialog() {
    FocusScope.of(context).unfocus();

    final emailController = TextEditingController();
    String? errorText;
    bool isLoadingDialog = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryBlue.withOpacity(0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    "Reset Password",
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    "Masukkan email akun kamu.\nLink reset akan dikirim melalui email.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 13.5,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: "email@gmail.com",
                      errorText: errorText,
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isLoadingDialog
                          ? null
                          : () async {
                              final email = emailController.text.trim();

                              if (email.isEmpty) {
                                setStateDialog(() {
                                  errorText = "Email wajib diisi";
                                });
                                return;
                              }

                              setStateDialog(() {
                                isLoadingDialog = true;
                                errorText = null;
                              });

                              try {
                                await _auth.resetPassword(email);

                                if (mounted) Navigator.pop(context);

                                showMessage(
                                  "Link reset password dikirim ke email",
                                );
                              } catch (e) {
                                setStateDialog(() {
                                  errorText = e
                                      .toString()
                                      .replaceAll("Exception:", "")
                                      .trim();
                                });
                              }

                              setStateDialog(() {
                                isLoadingDialog = false;
                              });
                            },
                      child: isLoadingDialog
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.6,
                              ),
                            )
                          : const Text("Kirim Link Reset"),
                    ),
                  ),

                  const SizedBox(height: 8),

                  TextButton(
                    onPressed: isLoadingDialog
                        ? null
                        : () {
                            Navigator.pop(context);
                          },
                    child: const Text("Batal"),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> handleLogin() async {
    setState(() {
      inputError = null;
      passwordError = null;
    });

    if (inputController.text.trim().isEmpty) {
      setState(() => inputError = "Email atau username wajib diisi");
    }

    if (passwordController.text.trim().isEmpty) {
      setState(() => passwordError = "Kata sandi wajib diisi");
    }

    if (inputError != null || passwordError != null) {
      triggerShake();
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = await _auth.login(
        inputController.text.trim(),
        passwordController.text.trim(),
      );

      if (user != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthGate()),
        );
      }
    } catch (e) {
      triggerShake();

      setState(() {
        passwordError = e.toString().replaceAll("Exception:", "").trim();
      });
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  void showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _shakeController.dispose();
    inputController.dispose();
    passwordController.dispose();
    super.dispose();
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
          "Kelola kasir dan laporan usaha lebih mudah",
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

                        // ✅ Header — animasi [0]
                        SlideTransition(
                          position: _slideAnimations[0],
                          child: FadeTransition(
                            opacity: _fadeAnimations[0],
                            child: _buildBrandHeader(),
                          ),
                        ),

                        const SizedBox(height: 30),

                        // ✅ Form — animasi [1], shake tetap di dalam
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
                              child: LoginForm(
                                inputController: inputController,
                                passwordController: passwordController,
                                obscurePassword: obscurePassword,
                                isLoading: isLoading,
                                onLogin: handleLogin,
                                onTogglePassword: () {
                                  setState(() {
                                    obscurePassword = !obscurePassword;
                                  });
                                },
                                onRegister: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const RegisterPage(),
                                    ),
                                  ).then((_) {
                                    // Replay animasi saat kembali dari register
                                    if (mounted) {
                                      _entranceController.reset();
                                      Future.delayed(
                                        const Duration(milliseconds: 100),
                                        () {
                                          if (mounted) {
                                            _entranceController.forward();
                                          }
                                        },
                                      );
                                    }
                                  });
                                },
                                onForgotPassword: showForgotPasswordDialog,
                                inputError: inputError,
                                passwordError: passwordError,
                              ),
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
