import 'package:flutter/material.dart';


abstract final class AppColors {
  
  static const Color background = Color(0xFFF3F6FC);
  static const Color surface = Color(0xFFFFFFFF);

  static const Color navy = Color(0xFF0A2260);
  static const Color navyLight = Color(0xFF16398F);
  static const Color secondary = Color(0xFFE7EEFC);
  static const Color border = Color(0xFFDCE4F2);
  static const Color textPrimary = Color(0xFF0F1B33);
  static const Color textSecondary = Color(0xFF5B6880);

  
  static const Color accent = Color(0xFF1B4DDB);
  static const Color accentLight = Color(0xFF7FA6FF);
  static const Color onAccent = Color(0xFFFFFFFF);


  static const Color error = Color(0xFFC23B3B);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color success = Color(0xFF17805A);
  static const Color warning = Color(0xFFB76E00);

 
  static const Color onNavy = Color(0xFFFFFFFF);
  static const Color onNavyMuted = Color(0xB3FFFFFF);
  static const Color onNavySubtle = Color(0x1FFFFFFF);

  static const Color shadow = Color(0x140A2260);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navy, navyLight],
  );
}
