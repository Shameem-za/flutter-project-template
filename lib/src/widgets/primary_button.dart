import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:the_responsive_builder/the_responsive_builder.dart';

import '../../app/theme/app_colors.dart';
import 'loader.dart';

/// Full-width pill CTA filled with [AppColors.primary] and a soft glow. Shows
/// a [Loader] while [isBusy]. Pass [trailingIcon] (e.g. [Icons.arrow_forward])
/// for the "Continue →" style.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.title,
    this.onPressed,
    this.isDisable = false,
    this.isBusy = false,
    this.height,
    this.backgroundColor,
    this.progressIndicatorColor,
    this.borderColor = Colors.transparent,
    this.fontSize,
    this.fontWeight = FontWeight.w600,
    this.borderRadius,
    this.textColor,
    this.trailingIcon,
    this.leadingIcon,
  });

  /// Shared CTA height so every primary button in the app matches.
  static double get defaultHeight => 48.dp;

  final String title;
  final VoidCallback? onPressed;
  final bool isDisable;
  final bool isBusy;
  final double? height;
  final Color? backgroundColor;
  final Color? progressIndicatorColor;
  final Color borderColor;
  final double? fontSize;
  final FontWeight fontWeight;

  /// Defaults to a full pill (half of [height]).
  final double? borderRadius;
  final Color? textColor;

  /// Icon drawn after [title], in the text colour.
  final IconData? trailingIcon;

  /// Icon drawn before [title], in the text colour.
  final IconData? leadingIcon;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _isPressed = false;

  void _updatePressedState(bool isPressed) {
    if (widget.onPressed != null && !widget.isBusy && !widget.isDisable) {
      if (mounted) {
        setState(() => _isPressed = isPressed);
      }
    }
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled =
        !widget.isDisable && !widget.isBusy && widget.onPressed != null;

    final Color fill = widget.backgroundColor ?? AppColors.primary;
    final Color backgroundColor = isEnabled ? fill : AppColors.disabled;

    final double height = widget.height ?? PrimaryButton.defaultHeight;
    final Color textColor = widget.textColor ?? Colors.white;
    final double fontSize = widget.fontSize ?? 16;

    return GestureDetector(
      onTapDown: (_) => _updatePressedState(true),
      onTapUp: (_) => _updatePressedState(false),
      onTapCancel: () => _updatePressedState(false),
      onTap: isEnabled ? _handleTap : null,
      child: MouseRegion(
        cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeInOut,
          height: height,
          width: double.maxFinite,
          transform: Matrix4.translationValues(0, _isPressed ? 2 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              widget.borderRadius ?? height / 2,
            ),
            color: backgroundColor,
            border: Border.all(color: widget.borderColor),
            boxShadow: (_isPressed || !isEnabled)
                ? null
                : [
                    BoxShadow(
                      color: fill.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: widget.isBusy
              ? Loader(color: widget.progressIndicatorColor ?? textColor)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.leadingIcon != null) ...[
                      Icon(
                        widget.leadingIcon,
                        color: textColor,
                        size: fontSize + 2,
                      ),
                      SizedBox(width: 10.dp),
                    ],
                    Flexible(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontSize: fontSize,
                          fontWeight: widget.fontWeight,
                        ),
                      ),
                    ),
                    if (widget.trailingIcon != null) ...[
                      SizedBox(width: 8.dp),
                      Icon(
                        widget.trailingIcon,
                        color: textColor,
                        size: fontSize + 2,
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
