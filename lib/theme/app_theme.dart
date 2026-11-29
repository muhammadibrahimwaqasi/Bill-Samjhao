import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design idea: "bill ko decode karna".
/// Ink-blue raat ki grid + bijli wala peela (volt) sirf zaroori jagah.
class AppColors {
  static const ink = Color(0xFF102A43); // main text + hero panels
  static const inkSoft = Color(0xFF334E68);
  static const volt = Color(0xFFF7C948); // accent: due-date meter, highlights
  static const paper = Color(0xFFEEF2F6); // app background
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFD9E2EC); // hairline borders
  static const muted = Color(0xFF627D98); // secondary text
  static const danger = Color(0xFFCF3F3F);
  static const dangerSoft = Color(0xFFFDECEC);
}

class AppText {
  /// Latin text: Bricolage Grotesque.
  static TextStyle font({
    double? size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.bricolageGrotesque(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  /// Urdu text: Noto Nastaliq Urdu (asal Urdu likhai wala font).
  static TextStyle urdu({double size = 16, Color? color}) =>
      GoogleFonts.notoNastaliqUrdu(fontSize: size, color: color, height: 2.0);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.ink).copyWith(
    primary: AppColors.ink,
    onPrimary: Colors.white,
    secondary: AppColors.volt,
    onSecondary: AppColors.ink,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    error: AppColors.danger,
    outline: AppColors.muted,
    outlineVariant: AppColors.line,
    surfaceContainerHighest: AppColors.paper,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);

  TextStyle? f(TextStyle? s) =>
      s == null ? null : GoogleFonts.bricolageGrotesque(textStyle: s);
  final t = base.textTheme;

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.paper,
    textTheme: t.copyWith(
      displayLarge: f(t.displayLarge),
      displayMedium: f(t.displayMedium),
      displaySmall: f(t.displaySmall),
      headlineLarge: f(t.headlineLarge),
      headlineMedium: f(t.headlineMedium),
      headlineSmall: f(t.headlineSmall),
      titleLarge: f(t.titleLarge),
      titleMedium: f(t.titleMedium),
      titleSmall: f(t.titleSmall),
      bodyLarge: f(t.bodyLarge),
      bodyMedium: f(t.bodyMedium),
      bodySmall: f(t.bodySmall),
      labelLarge: f(t.labelLarge),
      labelMedium: f(t.labelMedium),
      labelSmall: f(t.labelSmall),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle:
          AppText.font(size: 20, weight: FontWeight.w700, color: AppColors.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 54),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: AppText.font(size: 16, weight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(0, 54),
        side: const BorderSide(color: AppColors.line, width: 1.5),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: AppText.font(size: 15, weight: FontWeight.w600),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: AppText.font(size: 14, color: Colors.white),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
  );
}

/// Web/tablet pe content ko phone jitna chaura rakhta hai (centre mein).
class Constrained extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const Constrained({super.key, required this.child, this.maxWidth = 560});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: 1, // height child jitni (bottom bar mein poori screen na le)
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}

/// Safed panel, hairline border — shadow nahi.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = AppColors.surface,
    this.borderColor = AppColors.line,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
        ),
        child: child,
      );
}

/// Section ka heading + content.
class Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const Section({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: AppColors.inkSoft),
                  const SizedBox(width: 8),
                  Text(title,
                      style: AppText.font(
                          size: 17,
                          weight: FontWeight.w700,
                          color: AppColors.ink)),
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      );
}

/// AI ka likha text: Urdu ho to Nastaliq font + right-to-left.
class AiText extends StatelessWidget {
  final String text;
  final String language;
  final double size;
  final Color color;

  const AiText(
    this.text, {
    super.key,
    required this.language,
    this.size = 15,
    this.color = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    final isUrdu = language == 'urdu';
    return Text(
      text,
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      textAlign: TextAlign.start,
      style: isUrdu
          ? AppText.urdu(size: size, color: color)
          : AppText.font(size: size, color: color, height: 1.45),
    );
  }
}
