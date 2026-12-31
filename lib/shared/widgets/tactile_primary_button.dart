import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// Raised primary button matching the tactile physical card style.
/// Stays visibly button-shaped even when disabled.
class TactilePrimaryButton extends StatefulWidget {
  const TactilePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  State<TactilePrimaryButton> createState() => _TactilePrimaryButtonState();
}

class _TactilePrimaryButtonState extends State<TactilePrimaryButton> {
  bool _isPressed = false;

  static const double _maxEdge = 4.0;
  static const double _pressDrop = 3.0;
  static const double _radius = 16.0;

  bool get _isInteractive => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (!_isInteractive || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    if (!_isInteractive) return;
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 100);

    final isEnabled = widget.onPressed != null || widget.isLoading;
    final faceColor = isEnabled ? AppColors.primary : AppColors.border;
    final edgeColor =
        isEnabled ? AppColors.primaryEdge : AppColors.borderRaised;
    final labelColor =
        isEnabled ? AppColors.textPrimary : AppColors.textSecondary;

    final offsetY = _isPressed ? _pressDrop : 0.0;
    final bottomEdge = _isPressed ? (_maxEdge - _pressDrop) : _maxEdge;

    return AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: EdgeInsets.only(top: offsetY),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: (_isPressed || !isEnabled)
            ? const []
            : const [
                BoxShadow(
                  color: AppColors.shadowSoft,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(bottom: bottomEdge),
        decoration: BoxDecoration(
          color: edgeColor,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Material(
          color: faceColor,
          borderRadius: BorderRadius.circular(_radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _isInteractive ? _handleTap : null,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            splashColor: AppColors.emeraldGlow,
            highlightColor: AppColors.transparent,
            child: SizedBox(
              height: 52,
              child: Center(
                child: widget.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.textPrimary,
                          ),
                        ),
                      )
                    : Text(
                        widget.label,
                        style: textTheme.labelLarge?.copyWith(
                          color: labelColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
