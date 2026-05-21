import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';

class PremiumExportButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isLoading;
  final bool useNeonBorder;
  final Color? neonColor;

  const PremiumExportButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.useNeonBorder = true,
    this.neonColor,
  });

  @override
  State<PremiumExportButton> createState() => _PremiumExportButtonState();
}

class _PremiumExportButtonState extends State<PremiumExportButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final neonColor = widget.neonColor ?? AppColors.neonCyan;

    return GestureDetector(
      onTap: widget.isLoading ? null : widget.onPressed,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: widget.isLoading
                ? LinearGradient(
                    colors: [
                      neonColor.withValues(alpha: 0.1),
                      neonColor.withValues(alpha: 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: _isHovered
                        ? [
                            neonColor.withValues(alpha: 0.15),
                            neonColor.withValues(alpha: 0.08),
                          ]
                        : [
                            neonColor.withValues(alpha: 0.08),
                            neonColor.withValues(alpha: 0.02),
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            border: Border.all(
              color: _isHovered || widget.isLoading
                  ? neonColor.withValues(alpha: 0.8)
                  : neonColor.withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: neonColor.withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(neonColor),
                  ),
                )
                    .animate(onPlay: (controller) => controller.repeat())
                    .rotate(duration: const Duration(milliseconds: 1200))
              else
                Icon(
                  widget.icon,
                  color: neonColor,
                  size: 18,
                ),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: TextStyle(
                  color: neonColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
