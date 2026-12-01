import 'package:flutter/material.dart';
import 'package:wholesale_core/wholesale_core.dart';

/// 跟手机 App（apps/mobile/lib/app/theme.dart）同一个样子：白 / 浅灰底，一个主色（深青色）加中性灰，颜色只用在状态上。
/// 公司采购用电脑看：桌面的界面（表格、筛选），按钮和字比手机 App 小一点；状态一样用颜色加文字。
/// 各页不要自己写颜色，用这里的 colorScheme / textTheme / 常数。
class ProcureTheme {
  /// 主色：深青（跟手机 App 一样）
  static const seed = Color(0xFF0B5563);

  static const background = Color(0xFFF5F7F9);
  static const border = Color(0xFFE3E7EC);
  static const borderStrong = Color(0xFFCDD3DA);
  static const textPrimary = Color(0xFF17212B);
  static const textSecondary = Color(0xFF5B6673);

  static const good = Color(0xFF1E7A46);
  static const caution = Color(0xFF9A5B00);
  static const problem = Color(0xFFB42318);
  static const info = Color(0xFF1D5FB4);
  static const neutral = Color(0xFF5B6673);

  static const warningBg = Color(0xFFFFF6E5);
  static const warningBorder = Color(0xFFF1E3C4);

  /// 表格的表头底色
  static const tableHead = Color(0xFFF8FAFB);

  static const radius = 8.0;
  static const cardRadius = 10.0;

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: seed).copyWith(
      primary: seed,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFE2EFF1),
      onPrimaryContainer: const Color(0xFF053440),
      secondary: const Color(0xFF3F5560),
      secondaryContainer: const Color(0xFFE6EDEF),
      onSecondaryContainer: const Color(0xFF14313A),
      surface: Colors.white,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF8FAFB),
      surfaceContainer: const Color(0xFFF2F5F7),
      surfaceContainerHigh: const Color(0xFFECF0F3),
      surfaceContainerHighest: const Color(0xFFE5EAEE),
      outline: borderStrong,
      outlineVariant: border,
      error: problem,
      surfaceTint: Colors.transparent,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final b = base.textTheme;
    final text = b
        .copyWith(
          headlineSmall: b.headlineSmall?.copyWith(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3),
          titleLarge: b.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3),
          titleMedium: b.titleMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
          titleSmall: b.titleSmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w600, height: 1.35),
          bodyLarge: b.bodyLarge?.copyWith(fontSize: 15, height: 1.4),
          bodyMedium: b.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
          bodySmall: b.bodySmall?.copyWith(fontSize: 13, height: 1.35, color: textSecondary),
          labelLarge: b.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
          labelMedium: b.labelMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
          labelSmall: b.labelSmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
        )
        .apply(bodyColor: textPrimary, displayColor: textPrimary);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    OutlineInputBorder inputBorder(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: c, width: w),
    );
    const pad = EdgeInsets.symmetric(horizontal: 16, vertical: 10);

    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: background,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        toolbarHeight: 56,
        backgroundColor: Colors.white,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: const Border(bottom: BorderSide(color: border)),
        titleTextStyle: text.titleMedium?.copyWith(color: textPrimary, fontSize: 16),
        iconTheme: const IconThemeData(size: 22, color: textPrimary),
        actionsIconTheme: const IconThemeData(size: 22, color: textSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 40),
          textStyle: text.labelLarge,
          shape: shape,
          elevation: 0,
          padding: pad,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 40),
          textStyle: text.labelLarge,
          shape: shape,
          foregroundColor: seed,
          side: const BorderSide(color: borderStrong),
          padding: pad,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 36),
          textStyle: text.labelLarge,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        labelStyle: text.bodyMedium?.copyWith(color: textSecondary),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: seed),
        hintStyle: text.bodyMedium?.copyWith(color: const Color(0xFF8A94A0)),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        border: inputBorder(borderStrong),
        enabledBorder: inputBorder(borderStrong),
        focusedBorder: inputBorder(seed, 1.6),
        errorBorder: inputBorder(problem),
        focusedErrorBorder: inputBorder(problem, 1.6),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: textSecondary,
        titleTextStyle: text.bodyMedium?.copyWith(color: textPrimary, fontWeight: FontWeight.w500),
        subtitleTextStyle: text.bodySmall,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: scheme.primaryContainer,
        side: const BorderSide(color: borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        labelStyle: text.bodySmall?.copyWith(color: textPrimary),
        checkmarkColor: seed,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(0, 38),
          textStyle: text.labelLarge,
          side: const BorderSide(color: borderStrong),
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          foregroundColor: textSecondary,
          shape: shape,
        ),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: shape,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: border),
        ),
        textStyle: text.bodyMedium,
      ),
      badgeTheme: const BadgeThemeData(backgroundColor: problem, textColor: Colors.white),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
        titleTextStyle: text.titleLarge?.copyWith(color: textPrimary),
        contentTextStyle: text.bodyMedium?.copyWith(color: textPrimary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1F2A33),
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        shape: shape,
      ),
      dividerTheme: const DividerThemeData(space: 1, thickness: 1, color: border),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: seed, linearTrackColor: scheme.primaryContainer),
      checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: const Color(0xFF1F2A33), borderRadius: BorderRadius.circular(6)),
        textStyle: text.bodySmall?.copyWith(color: Colors.white),
      ),
    );
  }

  /// 订阅状态的颜色（一定跟文字一起出现）
  static Color subscriptionColor(SubscriptionState s) => switch (s) {
    SubscriptionState.trialing => info,
    SubscriptionState.active => good,
    SubscriptionState.pastDue => caution,
    _ => neutral,
  };
}
