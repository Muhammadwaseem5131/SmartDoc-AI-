import 'package:flutter/foundation.dart';
import 'package:smartdoc_ai/models/document_model.dart';
import 'package:smartdoc_ai/providers/doc_provider.dart';
import 'package:smartdoc_ai/services/image_enhancer_service.dart';

/// Lightweight [DocProvider] for widget tests (no file I/O).
class FakeDocProvider extends ChangeNotifier implements DocProvider {
  FakeDocProvider({
    List<DocumentModel>? documents,
    Map<String, String>? extractedTexts,
  })  : _documents = documents ?? [],
        _extractedTexts = extractedTexts ?? {};

  List<DocumentModel> _documents;
  final Map<String, String> _extractedTexts;

  void setExtractedTexts(Map<String, String> texts) {
    _extractedTexts
      ..clear()
      ..addAll(texts);
    notifyListeners();
  }

  @override
  List<DocumentModel> get documents => List.unmodifiable(_documents);

  @override
  Map<String, String> get extractedTexts => Map.unmodifiable(_extractedTexts);

  @override
  DocProviderState get state => DocProviderState.idle;

  @override
  String? get errorMessage => null;

  @override
  DocumentModel? get selectedDoc => null;

  @override
  List<DocumentModel> get processedDocuments =>
      _documents.where((d) => d.isProcessed).toList();

  @override
  Future<bool> pickAndAddDocument() async => false;

  @override
  Future<bool> addCameraScan(String path) async => false;

  @override
  Future<bool> pickAndAddMultipleDocuments() async => false;

  @override
  Future<void> deleteDocument(String id) async {}

  @override
  void selectDocument(DocumentModel doc) {}

  @override
  void clearSelection() {}

  @override
  void clearError() {}

  @override
  String getExtractedText(String docId) => _extractedTexts[docId] ?? '';

  @override
  Future<bool> reprocessImageOcr(
    String docId, {
    bool useEnhancedPrecision = false,
    EnhancementLevel enhancementLevel = EnhancementLevel.moderate,
    bool useBinaryImage = false,
  }) async =>
      false;
}
