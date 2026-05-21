import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/document_model.dart';
import '../services/cache_service.dart';
import '../services/file_parser_service.dart';
import '../services/storage_service.dart';
import '../services/gemini_service.dart';
import '../services/image_enhancer_service.dart';
import '../core/constants/app_constants.dart';

enum DocProviderState { idle, loading, error }

class DocProvider extends ChangeNotifier {
  List<DocumentModel> _documents = [];
  final Map<String, String> _extractedTexts = {};
  DocProviderState _state = DocProviderState.idle;
  String? _errorMessage;
  DocumentModel? _selectedDocument;

  List<DocumentModel> get documents => List.unmodifiable(_documents);
  Map<String, String> get extractedTexts => Map.unmodifiable(_extractedTexts);
  DocProviderState get state => _state;
  String? get errorMessage => _errorMessage;
  DocumentModel? get selectedDoc => _selectedDocument;

  // ─── Init ──────────────────────────────────────────────────────────────────
  DocProvider() {
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    _state = DocProviderState.loading;
    notifyListeners();
    _documents = await StorageService.loadDocuments();
    for (final doc in _documents) {
      if ((doc.extractedText ?? '').trim().isNotEmpty) {
        _extractedTexts[doc.id] = doc.extractedText!;
      } else {
        final cached = CacheService.instance.loadDocText(doc.id);
        if (cached != null && cached.trim().isNotEmpty) {
          _extractedTexts[doc.id] = cached;
        }
      }
    }
    _state = DocProviderState.idle;
    notifyListeners();
  }

  // ─── Upload ────────────────────────────────────────────────────────────────
  Future<bool> pickAndAddDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedExtensions,
        allowMultiple: false,
        withData: false,
      );
      if (result == null || result.files.isEmpty) return false;

      final file = result.files.first;
      if (file.path == null) return false;

      // Check size
      final size = await File(file.path!).length();
      if (size > AppConstants.maxFileSizeBytes) {
        _errorMessage = 'File is too large (max 20 MB)';
        notifyListeners();
        return false;
      }

      // Copy to app documents dir for persistence
      final appDir = await getApplicationDocumentsDirectory();
      final destDir = Directory('${appDir.path}/smartdoc_files');
      await destDir.create(recursive: true);
      final destPath = '${destDir.path}/${const Uuid().v4()}_${file.name}';
      await File(file.path!).copy(destPath);

      final ext = p.extension(file.name).replaceFirst('.', '').toLowerCase();
      final type = DocumentModel.typeFromExtension(ext);

      final doc = DocumentModel(
        id: const Uuid().v4(),
        name: file.name,
        path: destPath,
        type: type,
        sizeBytes: size,
        uploadedAt: DateTime.now(),
      );

      _documents.insert(0, doc);
      await StorageService.saveDocuments(_documents);

      // Background text extraction
      _extractTextBackground(doc);

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Upload failed: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> _extractTextBackground(
    DocumentModel doc, {
    bool useEnhancedPrecision = false,
    EnhancementLevel enhancementLevel = EnhancementLevel.moderate,
    bool useBinaryImage = false,
  }) async {
    String text;
    if (doc.type == DocumentType.image) {
      final apiKey = await StorageService.loadApiKey();
      if (apiKey != null && apiKey.isNotEmpty && apiKey != 'YOUR_GEMINI_API_KEY_HERE') {
        try {
          final enhanced = await ImageEnhancerService.enhanceWithLevel(
            doc.path,
            level: enhancementLevel,
          );
          final ocrPath = useBinaryImage
              ? (enhanced['binary']?.path ?? doc.path)
              : (enhanced['contrast']?.path ?? doc.path);

          final gemini = GeminiService(apiKey: apiKey);
          text = await gemini.extractStructuredDataFromImage(
            ocrPath,
            enhancedPrecision: useEnhancedPrecision,
          );
        } catch (e) {
          text = 'Image OCR failed: $e. You can chat with this document directly to ask questions.';
        }
      } else {
        text = 'Please enter your Gemini API Key in Settings to enable high-precision OCR, handwriting recognition, and layout reconstruction.';
      }
    } else {
      text = await FileParserService.extractText(doc.path);
    }

    final index = _documents.indexWhere((d) => d.id == doc.id);
    if (index != -1) {
      _extractedTexts[doc.id] = text;
      await CacheService.instance.cacheDocText(doc.id, text);
      _documents[index] = doc.copyWith(
        extractedText: text,
        isProcessed: true,
      );
      await StorageService.saveDocuments(_documents);
      notifyListeners();
    }
  }

  // Upgrade 7: Support real-time camera scanning imports
  Future<bool> addCameraScan(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return false;
      final size = await file.length();
      
      final appDir = await getApplicationDocumentsDirectory();
      final destDir = Directory('${appDir.path}/smartdoc_files');
      await destDir.create(recursive: true);
      final fileName = 'Camera_Scan_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final destPath = '${destDir.path}/${const Uuid().v4()}_$fileName';
      await file.copy(destPath);
      
      final doc = DocumentModel(
        id: const Uuid().v4(),
        name: fileName,
        path: destPath,
        type: DocumentType.image,
        sizeBytes: size,
        uploadedAt: DateTime.now(),
      );

      _documents.insert(0, doc);
      await StorageService.saveDocuments(_documents);

      _extractTextBackground(doc);

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Camera import failed: $e';
      notifyListeners();
      return false;
    }
  }

  // Upgrade 6: Support multi-file picking (Batch processing)
  Future<bool> pickAndAddMultipleDocuments() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedExtensions,
        allowMultiple: true,
        withData: false,
      );
      if (result == null || result.files.isEmpty) return false;

      final appDir = await getApplicationDocumentsDirectory();
      final destDir = Directory('${appDir.path}/smartdoc_files');
      await destDir.create(recursive: true);

      for (final file in result.files) {
        if (file.path == null) continue;
        final size = await File(file.path!).length();
        if (size > AppConstants.maxFileSizeBytes) continue;

        final destPath = '${destDir.path}/${const Uuid().v4()}_${file.name}';
        await File(file.path!).copy(destPath);

        final ext = p.extension(file.name).replaceFirst('.', '').toLowerCase();
        final type = DocumentModel.typeFromExtension(ext);

        final doc = DocumentModel(
          id: const Uuid().v4(),
          name: file.name,
          path: destPath,
          type: type,
          sizeBytes: size,
          uploadedAt: DateTime.now(),
        );

        _documents.insert(0, doc);
        _extractTextBackground(doc);
      }

      await StorageService.saveDocuments(_documents);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Batch upload failed: $e';
      notifyListeners();
      return false;
    }
  }

  // ─── Delete ────────────────────────────────────────────────────────────────
  Future<void> deleteDocument(String id) async {
    final doc = _documents.firstWhere((d) => d.id == id);
    try {
      await File(doc.path).delete();
    } catch (_) {}
    _documents.removeWhere((d) => d.id == id);
    _extractedTexts.remove(id);
    await StorageService.saveDocuments(_documents);
    notifyListeners();
  }

  // ─── Selection ─────────────────────────────────────────────────────────────
  void selectDocument(DocumentModel doc) {
    _selectedDocument = doc;
    notifyListeners();
  }

  void clearSelection() {
    _selectedDocument = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Re-run vision OCR (e.g. after Enhance Scan + Enhanced Precision toggle).
  Future<bool> reprocessImageOcr(
    String docId, {
    bool useEnhancedPrecision = false,
    EnhancementLevel enhancementLevel = EnhancementLevel.moderate,
    bool useBinaryImage = false,
  }) async {
    final index = _documents.indexWhere((d) => d.id == docId);
    if (index == -1) return false;

    final doc = _documents[index];
    if (doc.type != DocumentType.image) return false;

    _documents[index] = doc.copyWith(isProcessed: false);
    notifyListeners();

    await _extractTextBackground(
      doc,
      useEnhancedPrecision: useEnhancedPrecision,
      enhancementLevel: enhancementLevel,
      useBinaryImage: useBinaryImage,
    );
    return _documents[index].isProcessed;
  }

  // ─── Context builder ───────────────────────────────────────────────────────
  /// Returns docs that are processed and have extracted text.
  List<DocumentModel> get processedDocuments =>
      _documents.where((d) => d.isProcessed).toList();

  String getExtractedText(String docId) =>
      _extractedTexts[docId] ??
      _documents
          .firstWhere((d) => d.id == docId,
              orElse: () => DocumentModel(
                    id: '',
                    name: '',
                    path: '',
                    type: DocumentType.unknown,
                    sizeBytes: 0,
                    uploadedAt: DateTime.now(),
                  ))
          .extractedText ??
      '';
}
