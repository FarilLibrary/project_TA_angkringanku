import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../login_register/login_screen.dart';
import '../onboarding/onboarding_gate.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool isChecking = true;
  User? currentUser;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await user.reload();
    }

    if (!mounted) return;

    final refreshedUser = FirebaseAuth.instance.currentUser;

    setState(() {
      currentUser = refreshedUser;
      isChecking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isChecking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (currentUser == null) {
      return const LoginPage();
    }

    if (!currentUser!.emailVerified) {
      return const LoginPage();
    }

    return const OnboardingGate();
  }
}
