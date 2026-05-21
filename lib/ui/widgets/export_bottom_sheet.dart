import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/message_model.dart';
import '../../models/table_model.dart';
import '../../services/document_export_service.dart';
import '../../core/utils/export_file_launcher.dart';
import '../../core/utils/pdf_exporter.dart';
import '../components/glass_card.dart';

class ExportBottomSheet extends StatefulWidget {
  final ChatMessage message;

  const ExportBottomSheet({super.key, required this.message});

  @override
  State<ExportBottomSheet> createState() => _ExportBottomSheetState();
}

class _ExportBottomSheetState extends State<ExportBottomSheet> {
  bool _exporting = false;
  String? _statusText;

  Future<void> _export(int type) async {
    setState(() {
      _exporting = true;
      _statusText = 'Generating report...';
    });

    try {
      String filePath = '';

      if (type == 0) {
        // PDF Report
        setState(() => _statusText = 'Creating professional PDF...');
        filePath = await PdfExporter.exportAnswerAsPdf(widget.message);
      } else if (type == 1) {
        // Excel Spreadsheet
        setState(() => _statusText = 'Formatting Excel cells...');
        final tables = TableModel.parseMarkdown(widget.message.content);
        if (tables.isEmpty) {
          throw Exception('No structured tables found in this response to export to Excel.');
        }
        filePath = await DocumentExportService.exportToExcel(tables, reportName: 'SmartDoc_Excel');
      } else if (type == 2) {
        // Word Editable HTML
        setState(() => _statusText = 'Building editable Word report...');
        filePath = await DocumentExportService.exportToWordHtml(widget.message.content, reportName: 'SmartDoc_Word');
      }

      if (!mounted) return;

      setState(() {
        _exporting = false;
        _statusText = null;
      });

      if (mounted) {
        Navigator.pop(context);
        final labels = ['PDF', 'Excel', 'Word'];
        await ExportFileLauncher.showExportActionsDialog(
          context,
          filePath: filePath,
          formatLabel: labels[type.clamp(0, labels.length - 1)],
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _exporting = false;
          _statusText = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: ${e.toString().replaceAll('Exception:', '')}'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tables = TableModel.parseMarkdown(widget.message.content);
    final hasTables = tables.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.bgDark : AppColors.bgLight,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: _exporting
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 20),
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: 20),
                Text(
                  _statusText ?? 'Exporting...',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 20),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Export Document',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 20),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose your preferred format to export or share.',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 24),
                
                // PDF Export Card
                _exportTile(
                  title: 'Professional PDF Report',
                  sub: 'Best for sharing, presentation, and printing. Visual charts included.',
                  icon: Icons.picture_as_pdf_rounded,
                  color: const Color(0xFFEF4444),
                  onTap: () => _export(0),
                ),
                const SizedBox(height: 12),
                
                // Excel Export Card
                _exportTile(
                  title: 'Editable Excel Spreadsheet',
                  sub: 'Extract tables directly into rows, columns, and numeric cells.',
                  icon: Icons.table_chart_rounded,
                  color: const Color(0xFF22C55E),
                  enabled: hasTables,
                  onTap: () => _export(1),
                ),
                const SizedBox(height: 12),
                
                // Word Export Card
                _exportTile(
                  title: 'Editable Word Document (HTML)',
                  sub: 'A cleanly styled, fully editable document compatible with Microsoft Word.',
                  icon: Icons.article_rounded,
                  color: const Color(0xFF3B82F6),
                  onTap: () => _export(2),
                ),
                
                const SizedBox(height: 20),
              ],
            ),
    );
  }

  Widget _exportTile({
    required String title,
    required String sub,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.glassBgDark : AppColors.glassBgLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.glassBorderDark : AppColors.glassBorderLight,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sub,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark ? Colors.white38 : Colors.black38,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
