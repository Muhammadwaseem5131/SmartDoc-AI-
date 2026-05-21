import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document_model.dart';
import '../core/constants/app_constants.dart';
import 'cache_service.dart';

class StorageService {
  // ─── Documents ────────────────────────────────────────────────────────────
  static Future<List<DocumentModel>> loadDocuments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.kDocumentsKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => DocumentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveDocuments(List<DocumentModel> docs) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(docs.map((d) => d.toJson()).toList());
    await prefs.setString(AppConstants.kDocumentsKey, encoded);
  }

  // ─── API Key ──────────────────────────────────────────────────────────────
  static Future<String?> loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.kApiKeyKey);
  }

  static Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.kApiKeyKey, key);
  }

  // ─── Clear ────────────────────────────────────────────────────────────────
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await CacheService.instance.clearAll();
  }
}
