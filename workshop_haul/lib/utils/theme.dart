import 'package:flutter/material.dart';

/// WorkshopHaul 主题配置
/// 三平台 (Windows/Linux/Android) 完全一致的暗色主题
class AppTheme {
  // 配色方案 (与原 GTK 版一致)
  static const Color bgPrimary = Color(0xFF1E1E2E);      // 主背景
  static const Color bgSecondary = Color(0xFF313244);    // 卡片背景
  static const Color bgTertiary = Color(0xFF45475A);     // 边框/分隔线
  static const Color bgInput = Color(0xFF181825);        // 输入框背景

  static const Color textPrimary = Color(0xFFCDD6F4);    // 主文字
  static const Color textSecondary = Color(0xFFA6ADC8);  // 次要文字
  static const Color textMuted = Color(0xFF6C7086);      // 提示文字

  static const Color accent = Color(0xFF31748F);         // 主色调 (按钮)
  static const Color accentLight = Color(0xFF89B4FA);    // 高亮/链接
  static const Color success = Color(0xFFA6E3A1);        // 成功
  static const Color error = Color(0xFFF38BA8);          // 错误
  static const Color warning = Color(0xFFF9E2AF);        // 警告

  /// 获取主题数据
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,

      // 配色方案
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: accentLight,
        surface: bgSecondary,
        error: error,
        onPrimary: Colors.white,
        onSecondary: bgPrimary,
        onSurface: textPrimary,
        onError: Colors.white,
      ),

      // 脚手架背景
      scaffoldBackgroundColor: bgPrimary,

      // AppBar 主题
      appBarTheme: const AppBarTheme(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),

      // 卡片主题
      cardTheme: CardTheme(
        color: bgSecondary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: bgTertiary, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // 输入框主题
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgInput,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: bgTertiary),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: bgTertiary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: accentLight, width: 2),
        ),
        hintStyle: const TextStyle(color: textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),

      // 按钮主题
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // 文本按钮主题
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentLight,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
      ),

      // 进度条主题
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accentLight,
        linearTrackColor: bgInput,
      ),

      // 分割线主题
      dividerTheme: const DividerThemeData(
        color: bgTertiary,
        thickness: 1,
        space: 1,
      ),

      // 文字主题
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: textPrimary),
        displayMedium: TextStyle(color: textPrimary),
        displaySmall: TextStyle(color: textPrimary),
        headlineLarge: TextStyle(color: textPrimary),
        headlineMedium: TextStyle(color: textPrimary),
        headlineSmall: TextStyle(color: textPrimary),
        titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
        titleSmall: TextStyle(color: textSecondary),
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textPrimary),
        bodySmall: TextStyle(color: textSecondary),
        labelLarge: TextStyle(color: textPrimary),
        labelMedium: TextStyle(color: textSecondary),
        labelSmall: TextStyle(color: textMuted),
      ),

      // 图标主题
      iconTheme: const IconThemeData(
        color: textSecondary,
        size: 24,
      ),
    );
  }
}
