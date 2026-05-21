import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class ConfidenceBadge extends StatelessWidget {
  final int confidence;
  const ConfidenceBadge({super.key, required this.confidence});

  Color get _color {
    if (confidence >= 85) return AppColors.success;
    if (confidence >= 65) return AppColors.warning;
    return AppColors.error;
  }

  String get _label {
    if (confidence >= 85) return 'High';
    if (confidence >= 65) return 'Medium';
    return 'Low';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _color.withValues(alpha: 0.4)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.verified_rounded, color: _color, size: 12),
            const SizedBox(width: 5),
            Text('$confidence% Confidence · $_label',
                style: TextStyle(
                    color: _color, fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
        ),
      ],
    );
  }
}
