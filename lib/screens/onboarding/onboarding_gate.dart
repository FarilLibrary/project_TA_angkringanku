import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dashboard_navbar/homepage.dart.dart';
import 'onboarding_screen.dart';

class OnboardingGate extends StatefulWidget {
  const OnboardingGate({super.key});

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  bool isLoading = true;
  bool hasSeenOnboarding = false;

  String _getOnboardingKey(String uid) {
    return 'has_seen_onboarding_$uid';
  }

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        hasSeenOnboarding = false;
        isLoading = false;
      });

      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final key = _getOnboardingKey(user.uid);
    final status = prefs.getBool(key) ?? false;

    if (!mounted) return;

    setState(() {
      hasSeenOnboarding = status;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (hasSeenOnboarding) {
      return const HomePage();
    }

    return const OnboardingScreen();
  }
}
