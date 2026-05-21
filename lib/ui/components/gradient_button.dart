import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';

class GradientButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool fullWidth;
  final bool useNeonGlow;
  final Color? gradientStart;
  final Color? gradientEnd;

  const GradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.fullWidth = true,
    this.useNeonGlow = true,
    this.gradientStart,
    this.gradientEnd,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final start = widget.gradientStart ?? AppColors.primary;
    final end = widget.gradientEnd ?? AppColors.primaryDark;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: widget.fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [start, end],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: widget.useNeonGlow
              ? Border.all(
                  color: start.withValues(alpha: _isPressed ? 0.8 : 0.5),
                  width: 1.5,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: start.withValues(
                alpha: _isPressed ? 0.5 : 0.35,
              ),
              blurRadius: _isPressed ? 24 : 18,
              offset: _isPressed ? const Offset(0, 8) : const Offset(0, 6),
            ),
            if (widget.useNeonGlow)
              BoxShadow(
                color: start.withValues(alpha: 0.15),
                blurRadius: 32,
                offset: const Offset(0, 0),
              ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: Colors.white, size: 20),
              const SizedBox(width: 10),
            ],
            Text(
              widget.label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.2, duration: 400.ms);
  }
}

