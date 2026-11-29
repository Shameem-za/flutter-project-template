import 'package:flutter/material.dart';
import 'package:the_responsive_builder/the_responsive_builder.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_sizes.dart';

/// App-level messenger key. Wired into `MaterialApp.router` in `main.dart` so a
/// message keeps showing across a route change (e.g. the bounce to login on
/// session expiry).
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Fire-and-forget snackbars from anywhere — no `BuildContext` required.
///
/// Drawn as a rounded card instead of Material's dark bar: [AppColors.primary]
/// for info, light pink for errors.
class Alert {
  Alert._();

  static void showError(String message) => _show(message, isError: true);

  static void showInfo(String message) => _show(message);

  static void _show(String message, {bool isError = false}) {
    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: _AlertCard(message: message, isError: isError),
          behavior: SnackBarBehavior.floating,
          // The card paints its own surface and glow; the bar stays invisible
          // and unclipped so the shadow isn't cut off.
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: EdgeInsets.zero,
          clipBehavior: Clip.none,
          margin: EdgeInsets.fromLTRB(16.dp, 0, 16.dp, 16.dp),
        ),
      );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.message, required this.isError});

  final String message;
  final bool isError;

  // Error palette: light pink surface with rose text, soft enough not to
  // alarm but clearly different from the info card.
  static const Color _errorSurface = Color(0xFFFFE4E6);
  static const Color _errorBorder = Color(0xFFFECDD3);
  static const Color _errorIcon = Color(0xFFE11D48);
  static const Color _errorText = Color(0xFF9F1239);

  @override
  Widget build(BuildContext context) {
    final foreground = isError ? _errorText : Colors.white;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.dp, vertical: 12.dp),
          decoration: BoxDecoration(
            color: isError ? _errorSurface : AppColors.primary,
            borderRadius: BorderRadius.circular(16.dp),
            border: isError ? Border.all(color: _errorBorder) : null,
            boxShadow: [
              BoxShadow(
                color: (isError ? _errorIcon : AppColors.primary).withValues(
                  alpha: isError ? 0.15 : 0.35,
                ),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 32.dp,
                height: 32.dp,
                decoration: BoxDecoration(
                  color: isError
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.info_outline_rounded,
                  size: 18.dp,
                  color: isError ? _errorIcon : Colors.white,
                ),
              ),
              SizedBox(width: 12.dp),
              Expanded(
                child: Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
