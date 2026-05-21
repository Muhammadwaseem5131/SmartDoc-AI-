import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:path/path.dart' as p;
import '../core/constants/app_constants.dart';
import '../models/document_model.dart';
import '../models/message_model.dart';

// Simple class replacing Dart record syntax for compatibility
class _ImageFile {
  final String base64;
  final String mimeType;
  const _ImageFile(this.base64, this.mimeType);
}

/// Result returned by the agent after processing a query.
class AgentResult {
  final List<AgentStep> steps;
  final String answer;
  final int confidence;
  final List<String> documentsUsed;
  final String languageDetected;
  final Map<String, dynamic> dataPoints;

  const AgentResult({
    required this.steps,
    required this.answer,
    required this.confidence,
    required this.documentsUsed,
    required this.languageDetected,
    required this.dataPoints,
  });
}

class GeminiService {
  late final GenerativeModel _model;
  late final GenerativeModel _visionOcrModel;
  final String apiKey;

  GeminiService({required this.apiKey}) {
    _model = GenerativeModel(
      model: AppConstants.geminiModel,
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.2,
        topP: 0.9,
        maxOutputTokens: 4096,
      ),
      systemInstruction: Content.system(AppConstants.agentSystemPrompt),
    );
    
    _visionOcrModel = GenerativeModel(
      model: AppConstants.geminiModel,
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.1,
        topP: 0.95,
        maxOutputTokens: 8192,
      ),
      systemInstruction: Content.system(AppConstants.visionOcrSystemPrompt),
    );
  }

  /// Main agentic call: sends query + document context to Gemini.
  Future<AgentResult> analyzeWithAgent({
    required String userQuery,
    required List<DocumentModel> documents,
    required Map<String, String> extractedTexts,
    void Function(AgentStep step)? onStepAdded,
  }) async {
    // ── Step 1: Build document context ────────────────────────────────────
    final contextBuffer = StringBuffer();
    final imageFiles = <_ImageFile>[];

    for (final doc in documents) {
      final text = extractedTexts[doc.id] ?? '';
      if (doc.type == DocumentType.image && text.startsWith('[IMAGE_FILE:')) {
        final imgPath = text.replaceAll('[IMAGE_FILE:', '').replaceAll(
            '] This file will be sent to Gemini vision for analysis.', '');
        try {
          final bytes = await File(imgPath).readAsBytes();
          final b64 = base64Encode(bytes);
          final mimeType = _mimeType(imgPath);
          imageFiles.add(_ImageFile(b64, mimeType));
        } catch (_) {}
      } else {
        contextBuffer.writeln('=== Document: ${doc.name} ===');
        contextBuffer.writeln(text.length > 8000
            ? '${text.substring(0, 8000)}\n[...truncated...]'
            : text);
        contextBuffer.writeln();
      }
    }

    // ── Step 2: Compose parts ─────────────────────────────────────────────
    final parts = <Part>[];

    if (contextBuffer.isNotEmpty) {
      parts.add(TextPart(
        'DOCUMENT CONTEXT:\n${contextBuffer.toString()}\n\nUSER QUERY: $userQuery',
      ));
    } else {
      parts.add(TextPart('USER QUERY: $userQuery'));
    }

    for (final img in imageFiles) {
      parts.add(DataPart(img.mimeType, base64Decode(img.base64)));
    }

    // ── Step 3: Call Gemini ───────────────────────────────────────────────
    onStepAdded?.call(const AgentStep(
      title: '🔍 Reading documents',
      detail: 'Extracting relevant content from uploaded files...',
      isDone: false,
    ));

    final response = await _model.generateContent([Content.multi(parts)]);
    final raw = response.text ?? '';

    onStepAdded?.call(const AgentStep(
      title: '🧠 Reasoning',
      detail: 'Applying chain-of-thought reasoning to your query...',
      isDone: true,
    ));

    // ── Step 4: Parse JSON response ───────────────────────────────────────
    return _parseResponse(raw, documents);
  }

  AgentResult _parseResponse(String raw, List<DocumentModel> documents) {
    try {
      var clean = raw.trim();
      if (clean.startsWith('```')) {
        clean = clean
            .replaceFirst(RegExp(r'^```(?:json)?\n?'), '')
            .replaceFirst(RegExp(r'```$'), '')
            .trim();
      }

      final json = jsonDecode(clean) as Map<String, dynamic>;

      final steps = (json['thinking_steps'] as List<dynamic>? ?? [])
          .asMap()
          .entries
          .map((e) => AgentStep(
                title: 'Step ${e.key + 1}',
                detail: e.value as String,
                isDone: true,
              ))
          .toList();

      return AgentResult(
        steps: steps,
        answer: json['answer'] as String? ?? raw,
        confidence: (json['confidence'] as num?)?.toInt() ?? 70,
        documentsUsed:
            List<String>.from(json['documents_used'] as List<dynamic>? ?? []),
        languageDetected: json['language_detected'] as String? ?? 'english',
        dataPoints: (json['data_points'] as Map<String, dynamic>?) ?? {},
      );
    } catch (_) {
      return AgentResult(
        steps: [
          const AgentStep(
            title: 'Analysis Complete',
            detail: 'Processed query and generated response.',
            isDone: true,
          )
        ],
        answer: raw,
        confidence: 65,
        documentsUsed: documents.map((d) => d.name).toList(),
        languageDetected: 'english',
        dataPoints: {},
      );
    }
  }

  String _mimeType(String path) {
    switch (p.extension(path).toLowerCase()) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  /// Expose raw content generation for comparison and other auditing services.
  Future<String> generateRawContent(String prompt) async {
    final response = await _model.generateContent([Content.text(prompt)]);
    return response.text ?? '';
  }

  /// High-precision OCR, Handwriting, and Layout Reconstruction Vision extraction.
  Future<String> extractStructuredDataFromImage(
    String imagePath, {
    bool enhancedPrecision = false,
  }) async {
    final bytes = await File(imagePath).readAsBytes();
    final b64 = base64Encode(bytes);
    final mimeType = _mimeType(imagePath);

    final precisionPass = enhancedPrecision
        ? '''
ENHANCED PRECISION MODE (multi-pass):
- Pass 1: Read all text regions including faint/low-contrast areas.
- Pass 2: Re-check every digit, decimal point, comma, and date against the enhanced contrast.
- Pass 3: Cross-verify table row totals against quantity × unit price before finalizing JSON.
- Treat binarized/high-contrast input as authoritative for numerals.
'''
        : '';

    final prompt = '''
Perform a high-precision, multi-pass OCR on this document image.
$precisionPass
It may contain printed text, tables, columns, handwriting (English + Urdu), stamps, signatures, or logos.

Your goals:
1. Extract ALL text with 100% precision. Do not skip any numbers, dates, or signatures.
2. Recognize and extract handwritten text correctly. Contextually correct any spelling errors in handwriting.
3. Detect and reconstruct any tables as standard Markdown tables (with columns and rows).
4. Identify any stamps, signatures, or official seals. Describe their location, content, color, and authenticity (e.g. "[Stamp: Paid - Bank of Punjab, Blue ink, verified]").
5. Preserve the complete layout hierarchy (Headers, subheaders, items, totals).
6. Convert mixed Roman Urdu and English content properly.

Format your response in two parts:
1. A beautiful, human-readable markdown report with a header `# Document Scan: [Detected Type]`, key-value fields, reconstructed tables, and stamp descriptions.
2. At the very end of your response, append an exact, raw JSON block containing PRECISELY STRUCTURED data. The JSON block MUST be enclosed in ```json and ``` code blocks and match this exact schema:
{
  "document_type": "invoice" | "receipt" | "statement" | "balance_sheet" | "other",
  "date": "YYYY-MM-DD" or null,
  "currency": "PKR" | "USD" | "EUR" | etc.,
  "subtotal": 1250.00 (number or null),
  "tax_amount": 225.00 (number or null),
  "tax_rate_percent": 18.0 (number or null),
  "total": 1475.00 (number or null),
  "items": [
    {
      "description": "Item description string",
      "quantity": 1 (number),
      "unit_price": 1250.00 (number),
      "total_price": 1250.00 (number)
    }
  ],
  "stamps_count": 1 (number),
  "has_signature": true | false (boolean)
}

CRITICAL REQUIREMENTS FOR JSON OUTPUT:
- Return ONLY valid JSON that matches the schema above
- All numeric values must be numbers (not strings)
- "document_type" must be one of: invoice, receipt, statement, balance_sheet, other
- "currency" should match the document's currency code
- Use null for any missing or illegible values
- Do NOT include any text outside the JSON code block
- Ensure the JSON is parseable with zero errors
- If the document shows line items, extract each with description, quantity, unit_price, and total_price
- Extract exact numeric values as shown in the document

Example valid JSON:
```json
{
  "document_type": "invoice",
  "date": "2024-01-15",
  "currency": "PKR",
  "subtotal": 5000.00,
  "tax_amount": 900.00,
  "tax_rate_percent": 18.0,
  "total": 5900.00,
  "items": [
    {
      "description": "Service Fee",
      "quantity": 1,
      "unit_price": 5000.00,
      "total_price": 5000.00
    }
  ],
  "stamps_count": 1,
  "has_signature": true
}
```
''';

    final response = await _visionOcrModel.generateContent([
      Content.multi([
        TextPart(prompt),
        DataPart(mimeType, base64Decode(b64)),
      ])
    ]);
    
    return response.text ?? '';
  }
}
