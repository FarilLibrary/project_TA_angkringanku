import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'firebase_options.dart';
import 'package:aplikasi_akuntansi_angkringan/theme/app_theme.dart';
import 'package:aplikasi_akuntansi_angkringan/screens/splash/opening_splash_screen.dart';

import 'widgets/reponsive/app_device_frame.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('id_ID', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Akuntansi Angkringan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        return AppDeviceFrame(child: child ?? const SizedBox());
      },
      home: const OpeningSplashScreen(),
    );
  }
}
