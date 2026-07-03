import 'package:flutter/material.dart';

import '../../../../core/config/app_assets.dart';

/// Splash / flash screen saat aplikasi dibuka.
///
/// Sengaja TANPA animasi fade/scale dan logo diletakkan di TENGAH agar
/// tampil identik dengan native splash (flutter_native_splash). Dengan
/// posisi & ukuran yang sama, peralihan native splash → Flutter splash
/// jadi mulus sehingga terlihat seperti 1 flash (bukan logo yang muncul
/// dua kali). Navigasi (Login/Dashboard) ditangani redirect go_router
/// berdasarkan AuthStatus.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Logo di tengah layar, statis — meniru native splash.
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 96),
              child: Image.asset(AppAssets.srnLogo, fit: BoxFit.contain),
            ),
          ),
          // Indikator loading di bawah, tanpa menggeser posisi logo.
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: 48),
              child: SizedBox(
                height: 30,
                width: 30,
                child: CircularProgressIndicator(strokeWidth: 2.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
