import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/message_model.dart';
import '../../services/tts_service.dart';
import 'agent_thinking_widget.dart';
import 'chat_chart_widget.dart';
import 'confidence_badge.dart';
import 'typing_indicator.dart';

class ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final VoidCallback? onExport;

  const ChatBubble({super.key, required this.message, this.onExport});

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  bool _stepsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final isUser = widget.message.isUser;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[_AgentAvatar(), const SizedBox(width: 10)],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                // Thinking indicator
                if (widget.message.isThinking)
                  const TypingIndicator()
                else ...[
                  // Agent thinking steps
                  if (!isUser && widget.message.agentSteps.isNotEmpty)
                    AgentThinkingWidget(
                      steps: widget.message.agentSteps,
                      isExpanded: _stepsExpanded,
                      onToggle: () =>
                          setState(() => _stepsExpanded = !_stepsExpanded),
                    ),

                  // Bubble
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width < 600
                          ? MediaQuery.of(context).size.width * 0.85
                          : MediaQuery.of(context).size.width * 0.6,
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: isUser ? AppColors.primaryGradient : null,
                      color: isUser
                          ? null
                          : Theme.of(context).brightness == Brightness.dark
                              ? AppColors.cardDark
                              : AppColors.cardLight,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isUser ? 18 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 18),
                      ),
                      border: isUser
                          ? null
                          : Border.all(color: AppColors.borderDark, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        )
                      ],
                    ),
                    child: isUser
                        ? Text(widget.message.content,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14))
                        : MarkdownBody(
                            data: widget.message.content,
                            styleSheet: MarkdownStyleSheet(
                              p: const TextStyle(fontSize: 14, height: 1.5),
                              code: TextStyle(
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.1),
                                fontSize: 12,
                              ),
                            ),
                          ),
                  ),

                  // Visual Analysis Chart
                  if (!isUser &&
                      widget.message.dataPoints != null &&
                      widget.message.dataPoints!.isNotEmpty)
                    ChatChartWidget(dataPoints: widget.message.dataPoints!),

                  // Agent extras
                  if (!isUser && !widget.message.isThinking) ...[
                    const SizedBox(height: 8),

                    // Confidence
                    if (widget.message.confidence > 0)
                      ConfidenceBadge(confidence: widget.message.confidence),

                    // Docs used
                    if (widget.message.documentsUsed.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 6,
                          children: widget.message.documentsUsed
                              .map((d) => _DocChip(name: d))
                              .toList(),
                        ),
                      ),

                    // Action row
                    const SizedBox(height: 8),
                    Row(children: [
                      _ActionBtn(
                        icon: Icons.copy_rounded,
                        label: context.l10n.t('copy'),
                        onTap: () {
                          Clipboard.setData(
                              ClipboardData(text: widget.message.content));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(context.l10n.t('copied')),
                                duration: const Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      ValueListenableBuilder<String?>(
                        valueListenable:
                            TtsService.instance.currentlySpeakingId,
                        builder: (context, speakingId, _) {
                          final isSpeaking = speakingId == widget.message.id;
                          return _ActionBtn(
                            icon: isSpeaking
                                ? Icons.stop_rounded
                                : Icons.volume_up_rounded,
                            label: isSpeaking
                                ? context.l10n.t('stop')
                                : context.l10n.t('listen'),
                            onTap: () {
                              final isUrdu = widget.message.languageDetected ==
                                      'roman_urdu' ||
                                  widget.message.languageDetected == 'mixed';
                              TtsService.instance.speak(
                                widget.message.content,
                                widget.message.id,
                                isUrdu: isUrdu,
                              );
                            },
                            accent: isSpeaking,
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      if (widget.onExport != null)
                        _ActionBtn(
                          icon: Icons.picture_as_pdf_rounded,
                          label: context.l10n.t('exportPdf'),
                          onTap: widget.onExport!,
                          accent: true,
                        ),
                    ]),
                  ],
                ],
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class _AgentAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.primaryGradient,
          boxShadow: [
            BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 8)
          ],
        ),
        child: const Icon(Icons.auto_awesome_rounded,
            color: Colors.white, size: 18),
      );
}

class _DocChip extends StatelessWidget {
  final String name;
  const _DocChip({required this.name});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.info.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.attach_file_rounded,
              color: AppColors.info, size: 11),
          const SizedBox(width: 4),
          Text(name,
              style: const TextStyle(
                  color: AppColors.info,
                  fontSize: 10,
                  fontWeight: FontWeight.w500)),
        ]),
      );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: accent
                ? AppColors.primary.withValues(alpha: 0.12)
                : AppColors.borderDark.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon,
                size: 13,
                color:
                    accent ? AppColors.primary : AppColors.textDarkSecondary),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: accent
                        ? AppColors.primary
                        : AppColors.textDarkSecondary,
                    fontWeight: FontWeight.w500)),
          ]),
        ),
      );
}
