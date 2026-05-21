import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cache_service.dart';

class TtsVoiceOption {
  const TtsVoiceOption({required this.name, required this.locale});

  final String name;
  final String locale;
}

class TtsService {
  TtsService._() {
    _initFuture = _init();
  }

  static final TtsService instance = TtsService._();

  final FlutterTts _flutterTts = FlutterTts();
  final ValueNotifier<String?> currentlySpeakingId =
      ValueNotifier<String?>(null);
  final ValueNotifier<List<TtsVoiceOption>> availableVoices =
      ValueNotifier<List<TtsVoiceOption>>(<TtsVoiceOption>[]);

  late final Future<void> _initFuture;

  double pitch = 1.0;
  double rate = 0.5;
  bool urduMode = false;
  String? selectedVoiceName;
  String? selectedVoiceLocale;

  static const _pitchKey = 'tts_pitch';
  static const _rateKey = 'tts_rate';
  static const _urduKey = 'tts_urdu';
  static const _voiceNameKey = 'tts_voice_name';
  static const _voiceLocaleKey = 'tts_voice_locale';

  Future<void> ensureInitialized() => _initFuture;

  Future<void> _init() async {
    _flutterTts.setCompletionHandler(() {
      currentlySpeakingId.value = null;
    });
    _flutterTts.setErrorHandler((_) {
      currentlySpeakingId.value = null;
    });
    _flutterTts.setCancelHandler(() {
      currentlySpeakingId.value = null;
    });

    await _loadSettings();
    await _loadVoices();
    await CacheService.instance.cleanupTtsAudioCache();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    pitch = prefs.getDouble(_pitchKey) ?? 1.0;
    rate = prefs.getDouble(_rateKey) ?? 0.5;
    urduMode = prefs.getBool(_urduKey) ?? false;
    selectedVoiceName = prefs.getString(_voiceNameKey);
    selectedVoiceLocale = prefs.getString(_voiceLocaleKey);
  }

  Future<void> _loadVoices() async {
    try {
      final dynamic raw = await _flutterTts.getVoices;
      final voices = <TtsVoiceOption>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final name = item['name']?.toString();
            final locale = item['locale']?.toString();
            if (name != null && locale != null) {
              voices.add(TtsVoiceOption(name: name, locale: locale));
            }
          }
        }
      }
      voices.sort((a, b) => a.name.compareTo(b.name));
      availableVoices.value = voices;
    } catch (_) {
      availableVoices.value = const <TtsVoiceOption>[];
    }
  }

  Future<void> saveSettings({
    required double newPitch,
    required double newRate,
    required bool newUrduMode,
    String? newVoiceName,
    String? newVoiceLocale,
  }) async {
    pitch = newPitch;
    rate = newRate;
    urduMode = newUrduMode;
    selectedVoiceName = newVoiceName;
    selectedVoiceLocale = newVoiceLocale;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_pitchKey, newPitch);
    await prefs.setDouble(_rateKey, newRate);
    await prefs.setBool(_urduKey, newUrduMode);
    if ((newVoiceName ?? '').isEmpty) {
      await prefs.remove(_voiceNameKey);
      await prefs.remove(_voiceLocaleKey);
    } else {
      await prefs.setString(_voiceNameKey, newVoiceName!);
      await prefs.setString(_voiceLocaleKey, newVoiceLocale ?? '');
    }
  }

  Future<void> speak(String text, String messageId, {bool? isUrdu}) async {
    await ensureInitialized();

    if (currentlySpeakingId.value == messageId) {
      await stop();
      return;
    }

    await stop();
    currentlySpeakingId.value = messageId;

    final cleanText = _stripMarkdown(text);
    if (cleanText.isEmpty) {
      currentlySpeakingId.value = null;
      return;
    }

    final useUrdu = isUrdu ?? urduMode;
    final locale = useUrdu ? 'ur-PK' : 'en-US';

    try {
      await _flutterTts.setLanguage(locale);
      await _flutterTts.setPitch(pitch);
      await _flutterTts.setSpeechRate(useUrdu ? rate * 0.9 : rate);
      await _applySelectedVoice();
      await _flutterTts.speak(cleanText);
      unawaited(_synthesizeAndCache(cleanText, locale));
    } catch (_) {
      currentlySpeakingId.value = null;
    }
  }

  Future<void> _applySelectedVoice() async {
    final name = selectedVoiceName;
    final locale = selectedVoiceLocale;
    if ((name ?? '').isEmpty || (locale ?? '').isEmpty) return;

    try {
      await _flutterTts.setVoice({'name': name!, 'locale': locale!});
    } catch (_) {}
  }

  Future<void> _synthesizeAndCache(String text, String locale) async {
    try {
      final baseDir = await getApplicationSupportDirectory();
      final ttsDir = Directory('${baseDir.path}/tts_cache');
      await ttsDir.create(recursive: true);

      final hash = sha1
          .convert(
            utf8.encode(
              '$locale|$text|$pitch|$rate|${selectedVoiceName ?? ''}|${selectedVoiceLocale ?? ''}',
            ),
          )
          .toString();

      final filePath = '${ttsDir.path}/$hash.wav';
      final file = File(filePath);
      if (!file.existsSync()) {
        await _flutterTts.synthesizeToFile(text, filePath, true);
      }

      await CacheService.instance.addTtsAudioEntry(
        textHash: hash,
        filePath: filePath,
        locale: locale,
      );
    } catch (_) {}
  }

  Future<void> stop() async {
    await _flutterTts.stop();
    currentlySpeakingId.value = null;
  }

  String _stripMarkdown(String mdText) {
    return mdText
        .replaceAll(RegExp(r'\*\*|__'), '')
        .replaceAll(RegExp(r'\*|_'), '')
        .replaceAll(RegExp(r'#+\s'), '')
        .replaceAll(RegExp(r'`{1,3}[\s\S]*?`{1,3}'), '')
        .replaceAll(RegExp(r'\[(.*?)\]\(.*?\)'), r'\1')
        .trim();
  }
}
