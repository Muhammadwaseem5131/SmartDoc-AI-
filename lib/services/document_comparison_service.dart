import 'dart:convert';
import 'gemini_service.dart';
import '../models/document_model.dart';

class ComparisonField {
  final String fieldName;
  final String doc1Value;
  final String doc2Value;
  final String status; // 'match', 'mismatch', 'missing_doc1', 'missing_doc2'
  final String severity; // 'none', 'low', 'high'

  const ComparisonField({
    required this.fieldName,
    required this.doc1Value,
    required this.doc2Value,
    required this.status,
    required this.severity,
  });

  factory ComparisonField.fromJson(Map<String, dynamic> json) {
    return ComparisonField(
      fieldName: json['field_name'] as String? ?? '',
      doc1Value: json['doc1_value']?.toString() ?? '',
      doc2Value: json['doc2_value']?.toString() ?? '',
      status: json['status'] as String? ?? 'mismatch',
      severity: json['severity'] as String? ?? 'none',
    );
  }
}

class ComparisonResult {
  final String summary;
  final List<ComparisonField> fields;
  final List<String> uniquePoints;

  const ComparisonResult({
    required this.summary,
    required this.fields,
    required this.uniquePoints,
  });

  factory ComparisonResult.fromJson(Map<String, dynamic> json) {
    final fieldsList = (json['fields'] as List? ?? [])
        .map((f) => ComparisonField.fromJson(f as Map<String, dynamic>))
        .toList();
    final unique = List<String>.from(json['unique_points'] as List? ?? []);

    return ComparisonResult(
      summary: json['summary'] as String? ?? 'Comparison complete',
      fields: fieldsList,
      uniquePoints: unique,
    );
  }
}

class DocumentComparisonService {
  final GeminiService gemini;

  DocumentComparisonService({required this.gemini});

  /// Call Gemini to compare two documents' extracted text.
  Future<ComparisonResult> compareDocuments(
    DocumentModel doc1,
    DocumentModel doc2,
    String text1,
    String text2,
  ) async {
    final prompt = '''
You are an expert Enterprise Document Auditor. Compare these two documents and identify all similarities, discrepancies, and unique points.
Pakistani small businesses use these documents. Output a strict JSON response.

Document 1 Name: ${doc1.name}
Document 1 Content:
$text1

Document 2 Name: ${doc2.name}
Document 2 Content:
$text2

Verify matches and mismatches, especially in financial metrics like total amount, dates, quantities, names, and invoice numbers.

Strict JSON format:
{
  "summary": "A professional 2-3 sentence overview auditing the differences.",
  "fields": [
    {
      "field_name": "Invoice Number / Date / Total Amount / Vendor Name / Tax",
      "doc1_value": "value in doc 1",
      "doc2_value": "value in doc 2",
      "status": "match|mismatch|missing_doc1|missing_doc2",
      "severity": "none|low|high"
    }
  ],
  "unique_points": [
    "A feature or term unique to Document 1: ...",
    "A feature or term unique to Document 2: ..."
  ]
}
''';

    final response = await gemini.generateRawContent(prompt);
    
    try {
      var clean = response.trim();
      if (clean.startsWith('```')) {
        clean = clean
            .replaceFirst(RegExp(r'^```(?:json)?\n?'), '')
            .replaceFirst(RegExp(r'```$'), '')
            .trim();
      }
      final parsedJson = jsonDecode(clean) as Map<String, dynamic>;
      return ComparisonResult.fromJson(parsedJson);
    } catch (e) {
      // Fallback
      return ComparisonResult(
        summary: 'Error parsing comparison results: $e\n\nRaw answer: $response',
        fields: [],
        uniquePoints: [],
      );
    }
  }
}
