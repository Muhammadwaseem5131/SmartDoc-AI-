import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/html_exporter.dart';
import '../../core/utils/pdf_exporter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/message_model.dart';
import '../../providers/chat_provider.dart';
import '../../providers/doc_provider.dart';
import '../../services/analytics_service.dart';
import '../../services/cache_service.dart';
import '../widgets/chat_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _exporting = false;
  List<String> _recentVoiceInputs = const [];

  final List<String> _suggestions = [
    'Total sales in March?',
    'Kitne paise pending hain?',
    'Summarize this contract',
    'Show me top 5 expenses',
    'Konsa invoice unpaid hai?',
    'What are the key clauses?',
  ];

  @override
  void initState() {
    super.initState();
    _loadVoiceCache();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _loadVoiceCache() {
    setState(() {
      _recentVoiceInputs = CacheService.instance.loadRecentTranscripts();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    final docProvider = context.read<DocProvider>();
    final chatProvider = context.read<ChatProvider>();

    if (!chatProvider.hasApiKey) {
      _showApiKeyDialog();
      return;
    }

    await chatProvider.sendMessage(
      query: text,
      documents: docProvider.processedDocuments,
      extractedTexts: docProvider.extractedTexts,
    );
    _scrollToBottom();
  }

  void _showApiKeyDialog() {
    final ctrl = TextEditingController();
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.t('enterApiKey')),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'AIza...',
            prefixIcon: Icon(Icons.key_rounded),
          ),
          obscureText: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.t('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                context.read<ChatProvider>().setApiKey(ctrl.text.trim());
              }
              Navigator.pop(context);
            },
            child: Text(l10n.t('save')),
          ),
        ],
      ),
    );
  }

  Future<void> _exportMessage(ChatMessage msg) async {
    final l10n = context.l10n;
    setState(() => _exporting = true);
    try {
      final path = await PdfExporter.exportAnswerAsPdf(msg);
      await AnalyticsService.instance
          .logExport(format: 'pdf_single', messageCount: 1);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('pdfSaved', params: {'path': path})),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: l10n.t('print'),
            onPressed: () => PdfExporter.printAnswer(msg),
            textColor: Colors.white,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('exportFailed', params: {'error': '$e'})),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    if (mounted) setState(() => _exporting = false);
  }

  Future<void> _exportHistoryPdf(List<ChatMessage> msgs) async {
    final l10n = context.l10n;
    setState(() => _exporting = true);
    try {
      final path = await PdfExporter.exportChatHistoryAsPdf(msgs);
      await AnalyticsService.instance
          .logExport(format: 'pdf_full', messageCount: msgs.length);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('chatExported', params: {'path': path})),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: l10n.t('print'),
            onPressed: () => PdfExporter.printHistory(msgs),
            textColor: Colors.white,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('exportFailed', params: {'error': '$e'})),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    if (mounted) setState(() => _exporting = false);
  }

  Future<void> _exportHistoryHtml(List<ChatMessage> msgs) async {
    final l10n = context.l10n;
    setState(() => _exporting = true);
    try {
      final path = await HtmlExporter.exportChatHistoryAsHtml(msgs);
      await AnalyticsService.instance
          .logExport(format: 'html_full', messageCount: msgs.length);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('htmlSaved', params: {'path': path})),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('exportFailed', params: {'error': '$e'})),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    if (mounted) setState(() => _exporting = false);
  }

  Future<void> _showExportOptions(List<ChatMessage> msgs) async {
    final l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.t('exportAs'),
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_rounded),
                  title: Text(l10n.t('exportPdfOption')),
                  onTap: () {
                    Navigator.pop(context);
                    _exportHistoryPdf(msgs);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.html_rounded),
                  title: Text(l10n.t('exportHtmlOption')),
                  onTap: () {
                    Navigator.pop(context);
                    _exportHistoryHtml(msgs);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _cacheTranscript(String transcript) async {
    await CacheService.instance.addVoiceTranscript(transcript);
    await AnalyticsService.instance.logVoiceInput(charCount: transcript.length);
    _loadVoiceCache();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chat = context.watch<ChatProvider>();
    final docProv = context.watch<DocProvider>();
    final msgs = chat.messages;
    final hasMore = chat.hasMoreHistory;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.t('chatTitle'), style: const TextStyle(fontSize: 17)),
            Text(
              l10n.t('documentsLoaded',
                  params: {'count': '${docProv.processedDocuments.length}'}),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          if (msgs.isNotEmpty && !_exporting)
            IconButton(
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => _showExportOptions(chat.allMessages),
              tooltip: l10n.t('exportFullChat'),
            ),
          if (_exporting)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          if (msgs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              onPressed: () => context.read<ChatProvider>().clearMessages(),
              tooltip: l10n.t('clearChat'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: msgs.isEmpty
                ? _EmptyChatState(
                    suggestions: _suggestions,
                    onSuggestion: (s) {
                      _controller.text = s;
                      _send();
                    },
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    physics: const BouncingScrollPhysics(),
                    itemCount: msgs.length + (hasMore ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (hasMore && i == 0) {
                        return Align(
                          child: TextButton.icon(
                            onPressed: () => context
                                .read<ChatProvider>()
                                .loadOlderMessages(),
                            icon: const Icon(Icons.unfold_more_rounded),
                            label: Text(l10n.t('loadOlderMessages')),
                          ),
                        );
                      }
                      final msg = msgs[i - (hasMore ? 1 : 0)];
                      return ChatBubble(
                        message: msg,
                        onExport: msg.isAgent && !msg.isThinking
                            ? () => _exportMessage(msg)
                            : null,
                      )
                          .animate(delay: Duration(milliseconds: 18 * i))
                          .fadeIn(duration: 260.ms);
                    },
                  ),
          ),
          if (msgs.isEmpty)
            _SuggestionsBar(
              suggestions: _suggestions,
              onTap: (s) {
                _controller.text = s;
                _send();
              },
            ),
          _InputBar(
            controller: _controller,
            isThinking: chat.isThinking,
            exporting: _exporting,
            onSend: _send,
            recentVoiceInputs: _recentVoiceInputs,
            onTranscriptFinalized: _cacheTranscript,
            onUseRecentInput: (text) => setState(() => _controller.text = text),
          ),
        ],
      ),
    );
  }
}

class _EmptyChatState extends StatelessWidget {
  const _EmptyChatState(
      {required this.suggestions, required this.onSuggestion});

  final List<String> suggestions;
  final void Function(String) onSuggestion;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 40,
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
                  begin: 1.0,
                  end: 1.05,
                  duration: 2000.ms,
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 20),
            Text(
              l10n.t('askAnything'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(l10n.t('languageHint'),
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 28),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: suggestions.take(4).map((s) {
                return GestureDetector(
                  onTap: () => onSuggestion(s),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      s,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionsBar extends StatelessWidget {
  const _SuggestionsBar({required this.suggestions, required this.onTap});

  final List<String> suggestions;
  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: suggestions.map((s) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onTap(s),
              child: Chip(
                label: Text(s, style: const TextStyle(fontSize: 12)),
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                side:
                    BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _InputBar extends StatefulWidget {
  const _InputBar({
    required this.controller,
    required this.isThinking,
    required this.exporting,
    required this.onSend,
    required this.recentVoiceInputs,
    required this.onTranscriptFinalized,
    required this.onUseRecentInput,
  });

  final TextEditingController controller;
  final bool isThinking;
  final bool exporting;
  final VoidCallback onSend;
  final List<String> recentVoiceInputs;
  final Future<void> Function(String transcript) onTranscriptFinalized;
  final void Function(String text) onUseRecentInput;

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> with TickerProviderStateMixin {
  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  bool _speechEnabled = false;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.35).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _initSpeech();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize(
      onError: (_) => setState(() => _isListening = false),
      onStatus: (val) {
        if (val == 'done' || val == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
    if (mounted) setState(() {});
  }

  void _startListening() async {
    await _speechToText.listen(
      onResult: (result) async {
        final words = result.recognizedWords;
        setState(() => widget.controller.text = words);
        if (result.finalResult && words.trim().isNotEmpty) {
          await widget.onTranscriptFinalized(words.trim());
        }
      },
      listenOptions: SpeechListenOptions(localeId: 'en_US'),
    );
    setState(() => _isListening = true);
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.surfaceDark
            : AppColors.surfaceLight,
        border: Border(
            top:
                BorderSide(color: AppColors.borderDark.withValues(alpha: 0.5))),
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (widget.recentVoiceInputs.isNotEmpty) ...[
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (_, i) {
                    final text = widget.recentVoiceInputs[i];
                    return ActionChip(
                      onPressed: () => widget.onUseRecentInput(text),
                      label: Text(
                        text.length > 30 ? '${text.substring(0, 30)}...' : text,
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  },
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemCount: widget.recentVoiceInputs.length,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    enabled: !widget.isThinking && !_isListening,
                    maxLines: 4,
                    minLines: 1,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => widget.onSend(),
                    decoration: InputDecoration(
                      hintText: _isListening
                          ? l10n.t('listening')
                          : l10n.t('askPlaceholder'),
                      prefixIcon: _speechEnabled
                          ? Stack(
                              alignment: Alignment.center,
                              children: [
                                if (_isListening)
                                  AnimatedBuilder(
                                    animation: _pulseAnim,
                                    builder: (_, __) => Transform.scale(
                                      scale: _pulseAnim.value,
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.error
                                              .withValues(alpha: 0.2),
                                        ),
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  icon: Icon(
                                    _isListening ? Icons.mic : Icons.mic_none,
                                    color: _isListening
                                        ? AppColors.error
                                        : AppColors.primary,
                                  ),
                                  onPressed: _isListening
                                      ? _stopListening
                                      : _startListening,
                                ),
                              ],
                            )
                          : null,
                      suffixIcon: widget.isThinking
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: widget.isThinking || widget.exporting || _isListening
                      ? null
                      : widget.onSend,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: widget.isThinking || _isListening
                          ? const LinearGradient(
                              colors: [
                                AppColors.borderDark,
                                AppColors.borderDark
                              ],
                            )
                          : AppColors.primaryGradient,
                      boxShadow: widget.isThinking || _isListening
                          ? []
                          : [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.4),
                                blurRadius: 12,
                              ),
                            ],
                    ),
                    child: Icon(
                      widget.isThinking
                          ? Icons.hourglass_top_rounded
                          : Icons.send_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
