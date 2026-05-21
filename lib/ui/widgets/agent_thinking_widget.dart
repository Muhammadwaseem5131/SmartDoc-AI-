import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../models/message_model.dart';

class AgentThinkingWidget extends StatelessWidget {
  final List<AgentStep> steps;
  final bool isExpanded;
  final VoidCallback onToggle;

  const AgentThinkingWidget({
    super.key,
    required this.steps,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.3), width: 1),
        color: AppColors.accent.withValues(alpha: 0.06),
      ),
      child: Column(
        children: [
          // Header toggle
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withValues(alpha: 0.15),
                  ),
                  child: const Icon(Icons.psychology_rounded,
                      color: AppColors.accent, size: 16),
                ),
                const SizedBox(width: 10),
                Text('Agent Reasoning (${steps.length} steps)',
                    style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
                const Spacer(),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.accent,
                  size: 20,
                ),
              ]),
            ),
          ),

          // Steps
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 14, right: 14, bottom: 12),
              child: Column(
                children: steps.asMap().entries.map((e) {
                  final step = e.value;
                  return _StepRow(step: step, index: e.key)
                      .animate(delay: Duration(milliseconds: 60 * e.key))
                      .fadeIn(duration: 250.ms)
                      .slideX(begin: -0.05);
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final AgentStep step;
  final int index;
  const _StepRow({required this.step, required this.index});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step number / check
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: step.isDone
                  ? AppColors.success.withValues(alpha: 0.2)
                  : AppColors.accent.withValues(alpha: 0.15),
            ),
            child: step.isDone
                ? const Icon(Icons.check_rounded,
                    color: AppColors.success, size: 13)
                : Center(
                    child: Text('${index + 1}',
                        style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: AppColors.textDarkPrimary)),
                const SizedBox(height: 2),
                Text(step.detail,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textDarkSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
