import 'package:flutter/material.dart';

abstract final class RippoTheme {
  static const night = Color(0xFF020509);
  static const navy = Color(0xFF08192F);
  static const glass = Color(0xFF163353);
  static const ice = Color(0xFFA4D6FF);
  static const blue = Color(0xFF67AFFF);
  static const ink = Color(0xFFF5F7FA);
  static const muted = Color(0xFFADBDCF);
  static const edge = Color(0x504F779D);
  static const gutter = 24.0;
  static const corner = 28.0;
  static const pill = 40.0;
  static const blur = 10.0;
  static const ambientLight = [
    Color(0xBF193955),
    Color(0x80233D56),
    Color(0x000B1D31),
  ];
  static const floorLight = [
    Color(0xFFC0E2FF),
    Color(0xFF4283C8),
    Color(0xEA103F74),
    Color(0x8009203D),
    Color(0x00051422),
  ];
  static const cardTint = [
    Color(0xF128435C),
    Color(0xF2112132),
    Color(0xEB172D43),
    Color(0xF12C5073),
  ];
  static const glassTint = [
    Color(0x8657748F),
    Color(0x73162332),
    Color(0x78344F6C),
    Color(0x917DA5C8),
  ];
  static const glassLitTint = [
    Color(0xAA739CC0),
    Color(0x73162332),
    Color(0x78344F6C),
    Color(0x917DA5C8),
  ];
  static const shadow = BoxShadow(
    color: Color(0x48010305),
    blurRadius: 18,
    offset: Offset(0, 8),
  );
  static const press = Duration(milliseconds: 135);
  static const shift = Duration(milliseconds: 280);
  static const route = Duration(milliseconds: 360);
  static const reveal = Duration(milliseconds: 520);
  static const ease = Curves.easeOutCubic;
  static const spring = SpringDescription(mass: 1, stiffness: 340, damping: 32);
  static const title = TextStyle(
    fontSize: 36,
    height: 1.08,
    letterSpacing: -1.5,
    fontWeight: FontWeight.w500,
    color: ink,
  );
  static const caption = TextStyle(fontSize: 14, height: 1.35, color: muted);

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: blue,
          brightness: Brightness.dark,
        ).copyWith(
          primary: blue,
          surface: navy,
          onSurface: ink,
          onSurfaceVariant: muted,
          outline: edge,
        );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: night,
      dividerColor: edge,
      appBarTheme: const AppBarTheme(
        backgroundColor: night,
        foregroundColor: ink,
        elevation: 0,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: glass,
        contentTextStyle: TextStyle(color: ink),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static Duration timing(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

PageRoute<void> glassRoute(BuildContext context, Widget page) =>
    PageRouteBuilder<void>(
      transitionDuration: RippoTheme.timing(context, RippoTheme.route),
      reverseTransitionDuration: RippoTheme.timing(context, RippoTheme.shift),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation.drive(CurveTween(curve: RippoTheme.ease)),
        child: child,
      ),
    );
