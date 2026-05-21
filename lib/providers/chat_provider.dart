import 'dart:math';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../models/document_model.dart';
import '../models/message_model.dart';
import '../services/cache_service.dart';
import '../services/gemini_service.dart';
import '../services/storage_service.dart';

enum ChatState { idle, thinking, error }

class ChatProvider extends ChangeNotifier {
  static const int _pageSize = 20;

  final List<ChatMessage> _messages = [];
  ChatState _state = ChatState.idle;
  String? _errorMessage;
  String _apiKey = AppConstants.geminiApiKey;
  GeminiService? _gemini;
  int _visibleCount = _pageSize;
  bool _initialized = false;

  List<ChatMessage> get allMessages => List.unmodifiable(_messages);
  List<ChatMessage> get messages {
    final start = max(0, _messages.length - _visibleCount);
    return List.unmodifiable(_messages.sublist(start));
  }

  bool get hasMoreHistory => _messages.length > _visibleCount;
  ChatState get state => _state;
  String? get errorMessage => _errorMessage;
  String get apiKey => _apiKey;
  bool get isThinking => _state == ChatState.thinking;
  bool get isInitialized => _initialized;
  bool get hasApiKey =>
      _apiKey.isNotEmpty && _apiKey != 'YOUR_GEMINI_API_KEY_HERE';

  ChatProvider() {
    _init();
  }

  Future<void> _init() async {
    final saved = await StorageService.loadApiKey();
    if (saved != null && saved.isNotEmpty) {
      _apiKey = saved;
    }
    _gemini = GeminiService(apiKey: _apiKey);

    final cached = CacheService.instance.loadChatMessages();
    if (cached.isNotEmpty) {
      _messages
        ..clear()
        ..addAll(cached.map(ChatMessage.fromJson));
      _visibleCount = min(_messages.length, _pageSize);
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> setApiKey(String key) async {
    _apiKey = key;
    await StorageService.saveApiKey(key);
    _gemini = GeminiService(apiKey: key);
    notifyListeners();
  }

  void loadOlderMessages() {
    if (!hasMoreHistory) return;
    _visibleCount = min(_messages.length, _visibleCount + _pageSize);
    notifyListeners();
  }

  Future<void> sendMessage({
    required String query,
    required List<DocumentModel> documents,
    required Map<String, String> extractedTexts,
  }) async {
    if (query.trim().isEmpty || _state == ChatState.thinking) return;

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      content: query.trim(),
      role: MessageRole.user,
      createdAt: DateTime.now(),
    );
    _messages.add(userMsg);

    final agentMsgId = const Uuid().v4();
    _messages.add(
      ChatMessage(
        id: agentMsgId,
        content: '',
        role: MessageRole.agent,
        status: MessageStatus.thinking,
        createdAt: DateTime.now(),
      ),
    );

    _visibleCount = min(_messages.length, max(_visibleCount + 2, _pageSize));
    _state = ChatState.thinking;
    _errorMessage = null;
    notifyListeners();
    await _persistMessages();

    try {
      _gemini ??= GeminiService(apiKey: _apiKey);
      final liveSteps = <AgentStep>[];

      final result = await _gemini!.analyzeWithAgent(
        userQuery: query.trim(),
        documents: documents,
        extractedTexts: extractedTexts,
        onStepAdded: (step) {
          liveSteps.add(step);
          _updateAgentMessage(agentMsgId, steps: List.from(liveSteps));
        },
      );

      _updateAgentMessage(
        agentMsgId,
        content: result.answer,
        status: MessageStatus.done,
        steps: result.steps,
        confidence: result.confidence,
        documentsUsed: result.documentsUsed,
        languageDetected: result.languageDetected,
        dataPoints: result.dataPoints,
      );

      _state = ChatState.idle;
    } catch (e) {
      _updateAgentMessage(
        agentMsgId,
        content:
            'Sorry, an error occurred: $e\n\nPlease check your API key in Settings.',
        status: MessageStatus.error,
      );
      _state = ChatState.error;
      _errorMessage = e.toString();
    }

    notifyListeners();
    await _persistMessages();
  }

  void _updateAgentMessage(
    String id, {
    String? content,
    MessageStatus? status,
    List<AgentStep>? steps,
    int? confidence,
    List<String>? documentsUsed,
    String? languageDetected,
    Map<String, dynamic>? dataPoints,
  }) {
    final idx = _messages.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    _messages[idx] = _messages[idx].copyWith(
      content: content,
      status: status,
      agentSteps: steps,
      confidence: confidence,
      documentsUsed: documentsUsed,
      languageDetected: languageDetected,
      dataPoints: dataPoints,
    );
    notifyListeners();
  }

  Future<void> clearMessages() async {
    _messages.clear();
    _visibleCount = _pageSize;
    _state = ChatState.idle;
    _errorMessage = null;
    notifyListeners();
    await CacheService.instance.clearMessages();
  }

  void clearError() {
    _errorMessage = null;
    if (_state == ChatState.error) _state = ChatState.idle;
    notifyListeners();
  }

  Future<void> _persistMessages() async {
    await CacheService.instance
        .saveChatMessages(_messages.map((e) => e.toJson()).toList());
  }
}
