import 'dart:convert';
import 'dart:io';

import 'package:hive_flutter/hive_flutter.dart';

class CacheService {
  CacheService._();
  static final CacheService instance = CacheService._();

  static const _chatBox = 'chat_cache';
  static const _docBox = 'doc_cache';
  static const _voiceBox = 'voice_cache';

  static const _chatMessagesKey = 'messages_json';
  static const _voiceTranscriptsKey = 'recent_transcripts';
  static const _ttsAudioEntriesKey = 'tts_audio_entries';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<String>(_chatBox);
    await Hive.openBox<String>(_docBox);
    await Hive.openBox<String>(_voiceBox);
  }

  Box<String> get _chat => Hive.box<String>(_chatBox);
  Box<String> get _doc => Hive.box<String>(_docBox);
  Box<String> get _voice => Hive.box<String>(_voiceBox);

  Future<void> saveChatMessages(List<Map<String, dynamic>> messages) async {
    await _chat.put(_chatMessagesKey, jsonEncode(messages));
  }

  List<Map<String, dynamic>> loadChatMessages() {
    final raw = _chat.get(_chatMessagesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> clearMessages() async {
    await _chat.delete(_chatMessagesKey);
  }

  Future<void> cacheDocText(String docId, String text) async {
    await _doc.put(docId, text);
  }

  String? loadDocText(String docId) => _doc.get(docId);

  Future<void> clearDocCache() async {
    await _doc.clear();
  }

  Future<void> clearVoiceCache() async {
    await _voice.clear();
  }

  Future<void> addVoiceTranscript(String transcript) async {
    final trimmed = transcript.trim();
    if (trimmed.isEmpty) return;

    final existing = loadRecentTranscripts(limit: 50);
    final deduped = <String>[trimmed, ...existing.where((e) => e != trimmed)];
    await _voice.put(
      _voiceTranscriptsKey,
      jsonEncode(deduped.take(20).toList()),
    );
  }

  List<String> loadRecentTranscripts({int limit = 8}) {
    final raw = _voice.get(_voiceTranscriptsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.whereType<String>().take(limit).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addTtsAudioEntry({
    required String textHash,
    required String filePath,
    required String locale,
  }) async {
    final entries = loadRecentTtsAudio(limit: 100);
    final nowIso = DateTime.now().toIso8601String();

    final next = <Map<String, dynamic>>[
      {
        'textHash': textHash,
        'filePath': filePath,
        'locale': locale,
        'createdAt': nowIso,
      },
      ...entries.where(
        (e) => e['textHash'] != textHash && e['filePath'] != filePath,
      ),
    ];

    await _voice.put(
      _ttsAudioEntriesKey,
      jsonEncode(next.take(20).toList()),
    );
  }

  List<Map<String, dynamic>> loadRecentTtsAudio({int limit = 10}) {
    final raw = _voice.get(_ttsAudioEntriesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .take(limit)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> cleanupTtsAudioCache({
    int maxEntries = 20,
    int maxAgeDays = 7,
  }) async {
    final now = DateTime.now();
    final entries = loadRecentTtsAudio(limit: 200);

    final kept = <Map<String, dynamic>>[];
    for (final entry in entries) {
      final createdAtRaw = entry['createdAt'] as String?;
      final filePath = entry['filePath'] as String?;
      if (createdAtRaw == null || filePath == null) continue;

      final createdAt = DateTime.tryParse(createdAtRaw);
      if (createdAt == null) continue;
      if (now.difference(createdAt).inDays > maxAgeDays) {
        try {
          final file = File(filePath);
          if (file.existsSync()) {
            file.deleteSync();
          }
        } catch (_) {}
        continue;
      }

      kept.add(entry);
      if (kept.length >= maxEntries) break;
    }

    await _voice.put(_ttsAudioEntriesKey, jsonEncode(kept));
  }

  Future<void> clearAll() async {
    await _chat.clear();
    await _doc.clear();
    await _voice.clear();
  }
}
