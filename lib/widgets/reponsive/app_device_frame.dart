// ignore_for_file: deprecated_member_use

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';

class AppDeviceFrame extends StatefulWidget {
  final Widget child;

  const AppDeviceFrame({super.key, required this.child});

  @override
  State<AppDeviceFrame> createState() => _AppDeviceFrameState();
}

class _AppDeviceFrameState extends State<AppDeviceFrame>
    with WidgetsBindingObserver {
  bool? _lastIsTablet;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setOrientationByDevice();
    });
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setOrientationByDevice();
    });
  }

  Future<void> _setOrientationByDevice() async {
    if (!mounted) return;

    final mediaQuery = MediaQuery.maybeOf(context);
    if (mediaQuery == null) return;

    final size = mediaQuery.size;
    final shortestSide = min(size.width, size.height);

    final bool isTablet = shortestSide >= 600;

    if (_lastIsTablet == isTablet) return;
    _lastIsTablet = isTablet;

    if (isTablet) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    }
  }

  bool _shouldUseDeviceFrame(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    final bool isTablet = min(size.width, size.height) >= 600;
    final bool isLandscape = size.width > size.height;

    return isTablet || isLandscape;
  }

  double _frameWidth(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width;

    if (width >= 1000) return 460;
    if (width >= 700) return 440;
    return min(width, 430);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool useFrame = _shouldUseDeviceFrame(context);

    if (!useFrame) {
      return widget.child;
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      child: Center(
        child: Container(
          width: _frameWidth(context),
          height: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.background,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.28),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: widget.child,
        ),
      ),
    );
  }
}
