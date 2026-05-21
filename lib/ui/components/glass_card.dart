import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? accentColor;
  final bool enableBlur;
  final double blurAmount;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.onTap,
    this.accentColor,
    this.enableBlur = true,
    this.blurAmount = 20,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: widget.onTap,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: widget.enableBlur
            ? ClipRRect(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: widget.blurAmount,
                    sigmaY: widget.blurAmount,
                  ),
                  child: Container(
                    padding: widget.padding,
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(widget.borderRadius),
                      color: (isDark
                              ? AppColors.glassDark
                              : AppColors.glassLight)
                          .withValues(alpha: isDark ? 0.7 : 0.8),
                      border: Border.all(
                        color: widget.accentColor != null
                            ? widget.accentColor!.withValues(alpha: 0.6)
                            : (isDark
                                ? AppColors.borderDark.withValues(alpha: 0.4)
                                : AppColors.borderLight
                                    .withValues(alpha: 0.3)),
                        width: widget.accentColor != null ? 2 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.4 : 0.08,
                          ),
                          blurRadius: 24,
                          offset: _isHovered
                              ? const Offset(0, 12)
                              : const Offset(0, 8),
                        ),
                        if (widget.accentColor != null)
                          BoxShadow(
                            color: widget.accentColor!
                                .withValues(alpha: _isHovered ? 0.25 : 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 0),
                          ),
                      ],
                    ),
                    child: widget.child,
                  ),
                ),
              )
            : Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  color: (isDark
                          ? AppColors.glassDark
                          : AppColors.glassLight)
                      .withValues(alpha: isDark ? 0.8 : 0.9),
                  border: Border.all(
                    color: widget.accentColor != null
                        ? widget.accentColor!.withValues(alpha: 0.6)
                        : (isDark
                            ? AppColors.borderDark.withValues(alpha: 0.4)
                            : AppColors.borderLight.withValues(alpha: 0.3)),
                    width: widget.accentColor != null ? 2 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.3 : 0.06,
                      ),
                      blurRadius: 16,
                      offset: _isHovered
                          ? const Offset(0, 10)
                          : const Offset(0, 4),
                    ),
                  ],
                ),
                child: widget.child,
              ),
      ),
    );
  }
}
