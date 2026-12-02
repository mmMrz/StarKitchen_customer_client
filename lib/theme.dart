import 'package:material_ui/material_ui.dart';

/// 顾客端配色：珊瑚橙主色 + 薄荷绿辅助 + 奶油暖底。
///
/// 强调色只给「能点的东西」和状态用，大面积留给白卡与暖底，
/// 这样才像一个成熟产品，而不是满屏色块的 demo。
class AppColors {
  static const coral = Color(0xFFF4623F);
  static const coralDeep = Color(0xFFD94A29);
  static const coralSoft = Color(0xFFFFF0EA);
  static const mint = Color(0xFF17A98C);
  static const mintSoft = Color(0xFFE7F7F2);
  static const sun = Color(0xFFFFB020);
  static const sunSoft = Color(0xFFFFF6E3);
  static const ink = Color(0xFF1C1F24);
  static const inkSoft = Color(0xFF3D434B);
  static const muted = Color(0xFF818893);
  static const line = Color(0xFFEFE9E3);
  static const peach = Color(0xFFFFEDE6);
  static const bg = Color(0xFFFBF8F4);
  static const danger = Color(0xFFDC3D43);
}

/// 圆角只有三种角色：大面、卡片、可点小件。
class AppRadius {
  static const double surface = 30;
  static const double card = 22;
  static const double chip = 14;
  static const double pill = 999;
}

class AppShadows {
  static List<BoxShadow> soft = [
    BoxShadow(
      color: const Color(0xFF2A1D14).withValues(alpha: 0.06),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
  static List<BoxShadow> lifted = [
    BoxShadow(
      color: const Color(0xFF2A1D14).withValues(alpha: 0.10),
      blurRadius: 28,
      offset: const Offset(0, 14),
    ),
  ];
  static List<BoxShadow> accent = [
    BoxShadow(
      color: AppColors.coral.withValues(alpha: 0.26),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];
}

ThemeData buildCustomerTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.coral,
        surface: AppColors.bg,
      ).copyWith(
        primary: AppColors.coral,
        secondary: AppColors.mint,
        surface: AppColors.bg,
        onSurface: AppColors.ink,
        outline: AppColors.line,
        error: AppColors.danger,
      );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    splashFactory: InkSparkle.splashFactory,
    textTheme: base.textTheme
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink)
        .copyWith(
          // 字阶留断崖：标题不是「大一点的正文」
          displaySmall: base.textTheme.displaySmall?.copyWith(
            fontSize: 30,
            height: 1.18,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
            color: AppColors.ink,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontSize: 22,
            height: 1.25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: AppColors.ink,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            fontSize: 14,
            height: 1.5,
            color: AppColors.inkSoft,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            color: AppColors.muted,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      elevation: 0,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.coralSoft,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
      ),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected)
              ? AppColors.coral
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11.5,
          letterSpacing: 0.2,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.coral
              : AppColors.muted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        elevation: 0,
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip + 4),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip + 4),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.coral,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.chip + 2),
      ),
      contentTextStyle: const TextStyle(fontSize: 14, color: Colors.white),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(26)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.coral,
      strokeWidth: 2.6,
    ),
  );
}
