import 'package:flutter/material.dart';

enum DocumentType { pdf, excel, image, csv, unknown }

class DocumentModel {
  final String id;
  final String name;
  final String path;
  final DocumentType type;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String? extractedText;
  final bool isProcessed;

  const DocumentModel({
    required this.id,
    required this.name,
    required this.path,
    required this.type,
    required this.sizeBytes,
    required this.uploadedAt,
    this.extractedText,
    this.isProcessed = false,
  });

  DocumentModel copyWith({
    String? extractedText,
    bool? isProcessed,
  }) {
    return DocumentModel(
      id: id,
      name: name,
      path: path,
      type: type,
      sizeBytes: sizeBytes,
      uploadedAt: uploadedAt,
      extractedText: extractedText ?? this.extractedText,
      isProcessed: isProcessed ?? this.isProcessed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'type': type.name,
        'sizeBytes': sizeBytes,
        'uploadedAt': uploadedAt.toIso8601String(),
        'extractedText': extractedText,
        'isProcessed': isProcessed,
      };

  factory DocumentModel.fromJson(Map<String, dynamic> json) => DocumentModel(
        id: json['id'] as String,
        name: json['name'] as String,
        path: json['path'] as String,
        type: DocumentType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => DocumentType.unknown,
        ),
        sizeBytes: json['sizeBytes'] as int,
        uploadedAt: DateTime.parse(json['uploadedAt'] as String),
        extractedText: json['extractedText'] as String?,
        isProcessed: json['isProcessed'] as bool? ?? false,
      );

  // Helpers
  String get sizeLabel {
    if (sizeBytes < 1024) {
      return '$sizeBytes B';
    }
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData get icon {
    switch (type) {
      case DocumentType.pdf:
        return Icons.picture_as_pdf_rounded;
      case DocumentType.excel:
      case DocumentType.csv:
        return Icons.table_chart_rounded;
      case DocumentType.image:
        return Icons.image_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color get iconColor {
    switch (type) {
      case DocumentType.pdf:
        return const Color(0xFFEF4444);
      case DocumentType.excel:
        return const Color(0xFF22C55E);
      case DocumentType.csv:
        return const Color(0xFF3B82F6);
      case DocumentType.image:
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFF94A3B8);
    }
  }

  static DocumentType typeFromExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return DocumentType.pdf;
      case 'xlsx':
      case 'xls':
        return DocumentType.excel;
      case 'csv':
        return DocumentType.csv;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'webp':
        return DocumentType.image;
      default:
        return DocumentType.unknown;
    }
  }
}
