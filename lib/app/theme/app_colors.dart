import 'package:flutter/material.dart';

/// Centralised colour palette, kept separate from [AppTheme] so widgets can
/// reference brand colours directly without pulling in `ThemeData`.
///
/// Replace [primary] with the project's brand colour and add the rest of the
/// design system's colours here as screens need them.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF4C1D95);

  /// Fill of disabled controls such as an inactive `PrimaryButton`.
  static const Color disabled = Color(0xFF9E9E9E);
}
