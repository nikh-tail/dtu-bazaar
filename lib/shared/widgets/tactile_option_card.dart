import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// Physical, raised selectable card with a 4 px bottom edge, press depression,
/// spring-back release, Material ripple, haptic feedback, and check pop-in.
class TactileOptionCard extends StatefulWidget {
  const TactileOptionCard({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.enabled = true,
    this.showRadio = true,
    this.trailing,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final bool showRadio;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  State<TactileOptionCard> createState() => _TactileOptionCardState();
}

class _TactileOptionCardState extends State<TactileOptionCard> {
  bool _isPressed = false;

  static const double _maxEdge = 4.0;
  static const double _pressDrop = 3.0;
  static const double _radius = 16.0;

  void _setPressed(bool value) {
    if (!widget.enabled || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    if (!widget.enabled) return;
    HapticFeedback.lightImpact();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 110);

    final edgeColor =
        widget.selected ? AppColors.emerald : AppColors.borderRaised;
    final borderColor =
        widget.selected ? AppColors.emerald : AppColors.borderRaised;
    final borderWidth = widget.selected ? 2.0 : 1.5;
    final fillColor =
        widget.selected ? AppColors.emeraldSoft : AppColors.surface;

    final offsetY = _isPressed ? _pressDrop : 0.0;
    final bottomEdge = _isPressed ? (_maxEdge - _pressDrop) : _maxEdge;

    return AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(top: offsetY),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: _isPressed
            ? const []
            : const [
                BoxShadow(
                  color: AppColors.shadowSoft,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
                BoxShadow(
                  color: AppColors.shadowStrong,
                  blurRadius: 4,
                  offset: Offset(0, 2),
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
          color: fillColor,
          borderRadius: BorderRadius.circular(_radius - 1),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.enabled ? _handleTap : null,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            splashColor: AppColors.emeraldGlow,
            highlightColor: AppColors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius - 1),
                border: Border.all(
                  color: borderColor,
                  width: borderWidth,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: animDuration,
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: widget.selected
                          ? AppColors.emerald
                          : AppColors.iconTintNeutral,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.icon,
                      size: 18,
                      color: widget.selected
                          ? AppColors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight:
                            widget.selected ? FontWeight.w700 : FontWeight.w600,
                        fontSize: 13.5,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (widget.trailing != null && !widget.selected) ...[
                    const SizedBox(width: 4),
                    widget.trailing!,
                  ] else if (widget.showRadio) ...[
                    const SizedBox(width: 4),
                    _SelectionIndicator(
                      selected: widget.selected,
                      reduceMotion: reduceMotion,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionIndicator extends StatelessWidget {
  const _SelectionIndicator({
    required this.selected,
    required this.reduceMotion,
  });

  final bool selected;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    if (!selected) {
      return Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.borderRaised,
            width: 1.8,
          ),
        ),
      );
    }

    const checkIcon = Icon(
      Icons.check_circle_rounded,
      size: 22,
      color: AppColors.emerald,
    );

    if (reduceMotion) return checkIcon;

    return TweenAnimationBuilder<double>(
      key: const ValueKey('checked'),
      tween: Tween(begin: 0.4, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.elasticOut,
      builder: (_, scale, child) => Transform.scale(
        scale: scale,
        child: child,
      ),
      child: checkIcon,
    );
  }
}
