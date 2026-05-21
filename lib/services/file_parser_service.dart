import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:excel/excel.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class FileParserService {
  /// Extract plain text from any supported file.
  static Future<String> extractText(String filePath) async {
    final ext = p.extension(filePath).toLowerCase().replaceFirst('.', '');
    switch (ext) {
      case 'pdf':
        return _parsePdf(filePath);
      case 'xlsx':
      case 'xls':
        return _parseExcel(filePath);
      case 'csv':
        return _parseCsv(filePath);
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'webp':
        return _imageNote(filePath);
      default:
        return 'Unsupported file type: $ext';
    }
  }

  // ─── PDF ──────────────────────────────────────────────────────────────────
  static Future<String> _parsePdf(String path) async {
    try {
      final Uint8List bytes = await File(path).readAsBytes();
      final PdfDocument doc = PdfDocument(inputBytes: bytes);
      final PdfTextExtractor extractor = PdfTextExtractor(doc);
      final buf = StringBuffer();
      for (int i = 0; i < doc.pages.count; i++) {
        buf.writeln('--- Page ${i + 1} ---');
        buf.writeln(extractor.extractText(startPageIndex: i, endPageIndex: i));
      }
      doc.dispose();
      return buf.toString();
    } catch (e) {
      return 'PDF parse error: $e';
    }
  }

  // ─── Excel ────────────────────────────────────────────────────────────────
  static Future<String> _parseExcel(String path) async {
    try {
      final List<int> bytes = await File(path).readAsBytes();
      final Excel excel = Excel.decodeBytes(bytes);
      final buf = StringBuffer();

      for (final sheetName in excel.tables.keys) {
        final sheet = excel.tables[sheetName]!;
        buf.writeln('\n=== Sheet: $sheetName ===');
        for (final row in sheet.rows) {
          final cells =
              row.map((cell) => cell?.value?.toString() ?? '').toList();
          buf.writeln(cells.join('\t'));
        }
      }
      return buf.toString();
    } catch (e) {
      return 'Excel parse error: $e';
    }
  }

  // ─── CSV ──────────────────────────────────────────────────────────────────
  static Future<String> _parseCsv(String path) async {
    try {
      return await File(path).readAsString();
    } catch (e) {
      return 'CSV read error: $e';
    }
  }

  // ─── Image ────────────────────────────────────────────────────────────────
  static Future<String> _imageNote(String path) async {
    return '[IMAGE_FILE:$path] This file will be sent to Gemini vision for analysis.';
  }

  /// Returns MIME type string for images.
  static String imageMimeType(String path) {
    final ext = p.extension(path).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
