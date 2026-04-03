import 'package:flutter/material.dart';

/// Extension helpers used across the app
extension ContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;
  EdgeInsets get padding => MediaQuery.of(this).padding;
}

extension StringExtensions on String {
  bool get isValidPhone => RegExp(r'^\+?[0-9]{10,15}$').hasMatch(replaceAll(' ', ''));
  String get capitalizeFirst => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}

extension DoubleExtensions on double {
  /// Returns meters formatted as km or m
  String get asDistance {
    if (this >= 1000) {
      return '${(this / 1000).toStringAsFixed(1)} km';
    }
    return '${toStringAsFixed(0)} m';
  }
}

extension IntExtensions on int {
  /// Formats seconds as "Xh Ym" or "Y min"
  String get asDuration {
    if (this >= 3600) {
      final h = this ~/ 3600;
      final m = (this % 3600) ~/ 60;
      return '${h}h ${m}m';
    }
    return '${this ~/ 60} min';
  }
}
