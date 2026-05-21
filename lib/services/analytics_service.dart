import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  FirebaseAnalytics? _analytics;
  bool _enabled = false;

  bool get isEnabled => _enabled;
  FirebaseAnalyticsObserver? get observer => _enabled && _analytics != null
      ? FirebaseAnalyticsObserver(analytics: _analytics!)
      : null;

  Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _analytics = FirebaseAnalytics.instance;
      _enabled = true;
      await _analytics!.setAnalyticsCollectionEnabled(true);
    } catch (e) {
      _enabled = false;
      debugPrint('Analytics disabled: $e');
    }
  }

  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    if (!_enabled || _analytics == null) return;
    try {
      await _analytics!.logEvent(name: name, parameters: parameters);
    } catch (e) {
      debugPrint('Analytics event failed ($name): $e');
    }
  }

  Future<void> logVoiceInput({required int charCount}) {
    return logEvent(
      'voice_input_used',
      parameters: {'char_count': charCount},
    );
  }

  Future<void> logChartInteraction({
    required String chartType,
    required String key,
    required double value,
  }) {
    return logEvent(
      'chart_drill_down',
      parameters: {
        'chart_type': chartType,
        'point_key': key,
        'point_value': value,
      },
    );
  }

  Future<void> logExport({
    required String format,
    required int messageCount,
  }) {
    return logEvent(
      'analytics_export',
      parameters: {
        'format': format,
        'message_count': messageCount,
      },
    );
  }
}
