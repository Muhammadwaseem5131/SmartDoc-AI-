import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/export_file_launcher.dart';
import '../../l10n/app_localizations.dart';
import '../../models/document_model.dart';
import '../../models/table_model.dart';
import '../../providers/doc_provider.dart';
import '../../services/data_analysis_service.dart';
import '../../services/document_export_service.dart';
import '../../services/image_enhancer_service.dart';
import '../components/audit_status_card.dart';
import '../components/glass_card.dart';
import '../components/premium_export_button.dart';
import 'chat_screen.dart';

class DocumentDetailScreen extends StatefulWidget {
  const DocumentDetailScreen({super.key, required this.document});

  final DocumentModel document;

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  late DocumentModel _document;
  bool _useEnhancedOcr = false;
  bool _isEnhancing = false;
  bool _isReprocessingOcr = false;
  bool _isExporting = false;
  String _exportType = ''; // Track which export is running
  File? _enhancedContrastImage;
  File? _enhancedBinaryImage;
  EnhancementLevel _enhancementLevel = EnhancementLevel.moderate;

  @override
  void initState() {
    super.initState();
    _document = widget.document;
  }

  Future<void> _runEnhancedOcr() async {
    if (_document.type != DocumentType.image) return;

    setState(() => _isReprocessingOcr = true);
    final provider = context.read<DocProvider>();

    try {
      if (_enhancedContrastImage == null) {
        await _enhanceImage();
      }

      final ok = await provider.reprocessImageOcr(
        _document.id,
        useEnhancedPrecision: _useEnhancedOcr,
        enhancementLevel: _enhancementLevel,
        useBinaryImage: _useEnhancedOcr,
      );

      if (!mounted) return;

      try {
        final updated = provider.documents.firstWhere(
          (d) => d.id == _document.id,
        );
        setState(() => _document = updated);
      } catch (_) {}

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? '✓ Enhanced Precision OCR complete'
                : 'OCR could not complete — check API key in Settings',
          ),
          backgroundColor: ok ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enhanced OCR failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isReprocessingOcr = false);
    }
  }

  Future<void> _enhanceImage() async {
    if (_document.type != DocumentType.image) return;

    setState(() => _isEnhancing = true);

    try {
      final enhanced = await ImageEnhancerService.enhanceWithLevel(
        _document.path,
        level: _enhancementLevel,
      );

      setState(() {
        _enhancedContrastImage = enhanced['contrast'];
        _enhancedBinaryImage = enhanced['binary'];
        _isEnhancing = false;
      });
    } catch (e) {
      setState(() => _isEnhancing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enhancement failed: $e')),
        );
      }
    }
  }

  Future<void> _exportToExcel() async {
    setState(() {
      _isExporting = true;
      _exportType = 'Excel';
    });

    try {
      // Parse tables from extracted text if available
      List<TableModel> tables = [];
      if (_document.extractedText != null && _document.extractedText!.isNotEmpty) {
        tables = TableModel.parseMarkdown(_document.extractedText!);
      }

      // If no tables found, create a default one from extracted text
      if (tables.isEmpty && _document.extractedText != null) {
        tables = [
          TableModel(
            headers: ['Content'],
            rows: [
              [_document.extractedText!.length > 1000
                  ? _document.extractedText!.substring(0, 1000)
                  : _document.extractedText!],
            ],
            title: 'Extracted Content',
          ),
        ];
      }

      if (tables.isEmpty) {
        throw Exception('No content to export');
      }

      final filePath = await DocumentExportService.exportToExcel(
        tables,
        reportName: _document.name,
      );

      if (mounted) {
        setState(() => _isExporting = false);
        _showExportSuccess('Excel', filePath);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isExporting = false);
        _showExportError('Excel', e.toString());
      }
    }
  }

  Future<void> _exportToWord() async {
    setState(() {
      _isExporting = true;
      _exportType = 'Word';
    });

    try {
      final content = _document.extractedText ?? 'No content available';

      final filePath = await DocumentExportService.exportToWordHtml(
        content,
        reportName: _document.name,
      );

      if (mounted) {
        setState(() => _isExporting = false);
        _showExportSuccess('Word', filePath);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isExporting = false);
        _showExportError('Word', e.toString());
      }
    }
  }

  Future<void> _exportToPdf() async {
    setState(() {
      _isExporting = true;
      _exportType = 'PDF';
    });

    try {
      // Parse tables from extracted text if available
      List<TableModel> tables = [];
      if (_document.extractedText != null && _document.extractedText!.isNotEmpty) {
        tables = TableModel.parseMarkdown(_document.extractedText!);
      }

      // If no tables found, create a default one from extracted text
      if (tables.isEmpty && _document.extractedText != null) {
        tables = [
          TableModel(
            headers: ['Content'],
            rows: [
              [_document.extractedText!.length > 1000
                  ? _document.extractedText!.substring(0, 1000)
                  : _document.extractedText!],
            ],
            title: 'Extracted Content',
          ),
        ];
      }

      if (tables.isEmpty) {
        throw Exception('No content to export');
      }

      final filePath = await DocumentExportService.exportToPdf(
        tables,
        reportName: _document.name,
        documentTitle: _document.name,
        auditStatus: _document.isProcessed ? 'Verified' : 'Pending',
        complianceFlag: true,
      );

      if (mounted) {
        setState(() => _isExporting = false);
        _showExportSuccess('PDF', filePath);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isExporting = false);
        _showExportError('PDF', e.toString());
      }
    }
  }

  void _showExportSuccess(String format, String filePath) {
    ExportFileLauncher.showExportActionsDialog(
      context,
      filePath: filePath,
      formatLabel: format,
    );
  }

  void _showExportError(String format, String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✗ Failed to export to $format: ${error.split(':').last.trim()}'),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final document = _document;

    return Scaffold(
      floatingActionButton: document.extractedText != null &&
              document.extractedText!.isNotEmpty
          ? _buildExportFabRow()
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      document.iconColor.withValues(alpha: 0.2),
                      AppColors.bgDark,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: document.iconColor.withValues(alpha: 0.15),
                          border: Border.all(
                            color: document.iconColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Icon(document.icon,
                            color: document.iconColor, size: 36),
                      ),
                    ],
                  ),
                ),
              ),
              title: Text(
                document.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                [
                  GlassCard(
                    enableBlur: true,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('fileInfo'),
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        _InfoRow(
                          label: l10n.t('type'),
                          value: document.type.name.toUpperCase(),
                        ),
                        const SizedBox(height: 8),
                        _InfoRow(
                            label: l10n.t('size'), value: document.sizeLabel),
                        const SizedBox(height: 8),
                        _InfoRow(
                          label: l10n.t('uploaded'),
                          value: _formatDate(document.uploadedAt),
                        ),
                        const SizedBox(height: 8),
                        _InfoRow(
                          label: l10n.t('status'),
                          value: document.isProcessed
                              ? l10n.t('ready')
                              : l10n.t('processing'),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.1, duration: 400.ms),
                  const SizedBox(height: 16),
                  if (document.type == DocumentType.image) ...[
                   GlassCard(
                     enableBlur: true,
                     padding: const EdgeInsets.all(8),
                     child: ClipRRect(
                       borderRadius: BorderRadius.circular(16),
                       child: Image.file(
                         File(document.path),
                         width: double.infinity,
                         fit: BoxFit.contain,
                         errorBuilder: (_, __, ___) => const Padding(
                           padding: EdgeInsets.all(24),
                           child: Icon(
                             Icons.broken_image_rounded,
                             size: 48,
                             color: AppColors.textDarkSecondary,
                           ),
                         ),
                       ),
                     ),
                   )
                       .animate(delay: 100.ms)
                       .fadeIn(duration: 400.ms)
                       .slideY(begin: 0.1, duration: 400.ms),
                    const SizedBox(height: 20),
                    // Image Enhancement Panel
                    _buildEnhancementPanel(context, isDark),
                    const SizedBox(height: 16),
                  ],
                  if (document.extractedText != null &&
                      document.extractedText!.isNotEmpty) ...[
                    Builder(
                      builder: (context) {
                        final auditResult = DataAnalysisService.auditDocumentText(document.extractedText!);
                        
                        // If it's a generic text document without structured JSON, we don't show the audit card
                        if (auditResult.documentType == 'unknown' && 
                            auditResult.mathDiscrepancies.isNotEmpty && 
                            auditResult.mathDiscrepancies.first.contains('Could not extract structured JSON')) {
                          return const SizedBox.shrink();
                        }
                        
                        final allIssues = [
                          ...auditResult.mathDiscrepancies,
                          ...auditResult.taxComplianceFlags.where((f) => f.contains('⚠') || f.contains('CRITICAL')),
                          ...auditResult.zakatFlags.where((f) => f.contains('⚠')),
                        ];
                        
                        final confidenceScore = auditResult.isMathCorrect 
                            ? (auditResult.isTaxCompliant ? 95 : 80)
                            : (90 - auditResult.mathDiscrepancies.length * 15 - (auditResult.isTaxCompliant ? 0 : 10)).clamp(10, 95);

                        final isHealthy = auditResult.isMathCorrect && auditResult.isTaxCompliant;
                        final statusLabel = auditResult.isMathCorrect 
                            ? (auditResult.isTaxCompliant ? 'Clean Financial & Tax Audit' : 'Math Correct but Tax Non-Compliant')
                            : 'Financial Math Errors Detected';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AuditStatusCard(
                              title: '${auditResult.documentType.toUpperCase()} Financial Audit',
                              status: statusLabel,
                              confidenceScore: confidenceScore,
                              icon: isHealthy 
                                  ? Icons.verified_user_rounded 
                                  : (auditResult.isMathCorrect ? Icons.gpp_maybe_rounded : Icons.gpp_bad_rounded),
                              accentColor: isHealthy 
                                  ? AppColors.success 
                                  : (auditResult.isMathCorrect ? AppColors.warning : AppColors.error),
                              issues: allIssues,
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      }
                    ),
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.text_snippet_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n.t('extractedPreview'),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontSize: 15),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            document.extractedText!.length > 600
                                ? '${document.extractedText!.substring(0, 600)}...'
                                : document.extractedText!,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontFamily: 'monospace',
                                  height: 1.5,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ChatScreen()),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(l10n.t('askAboutThisDoc')),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportFabRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: _buildExportButton(
              icon: Icons.table_chart_rounded,
              label: 'Excel',
              onPressed: _isExporting ? null : _exportToExcel,
              isLoading: _isExporting && _exportType == 'Excel',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildExportButton(
              icon: Icons.description_rounded,
              label: 'Word',
              onPressed: _isExporting ? null : _exportToWord,
              isLoading: _isExporting && _exportType == 'Word',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildExportButton(
              icon: Icons.picture_as_pdf_rounded,
              label: 'PDF',
              onPressed: _isExporting ? null : _exportToPdf,
              isLoading: _isExporting && _exportType == 'PDF',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancementPanel(BuildContext context, bool isDark) {
    final l10n = context.l10n;
    
    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
      ),
      child: ExpansionTile(
        title: Row(
          children: [
            const Icon(Icons.auto_fix_high_rounded, 
                color: AppColors.primary, size: 20),
            const SizedBox(width: 12),
            Text('Enhance Scan',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
        backgroundColor: isDark
            ? AppColors.cardDark.withValues(alpha: 0.5)
            : AppColors.cardLight.withValues(alpha: 0.5),
        collapsedBackgroundColor: isDark
            ? AppColors.cardDark.withValues(alpha: 0.7)
            : AppColors.cardLight,
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Enhancement Level Selector
                Text(
                  'Enhancement Level',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _LevelButton(
                        label: 'Light',
                        isSelected: _enhancementLevel == EnhancementLevel.light,
                        onTap: () => setState(() => 
                            _enhancementLevel = EnhancementLevel.light),
                      ),
                      const SizedBox(width: 8),
                      _LevelButton(
                        label: 'Moderate',
                        isSelected: _enhancementLevel == EnhancementLevel.moderate,
                        onTap: () => setState(() => 
                            _enhancementLevel = EnhancementLevel.moderate),
                      ),
                      const SizedBox(width: 8),
                      _LevelButton(
                        label: 'Aggressive',
                        isSelected: _enhancementLevel == EnhancementLevel.aggressive,
                        onTap: () => setState(() => 
                            _enhancementLevel = EnhancementLevel.aggressive),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Enhance Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isEnhancing ? null : _enhanceImage,
                    icon: _isEnhancing
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(
                                  Theme.of(context).colorScheme.onPrimary),
                            ),
                          )
                        : const Icon(Icons.auto_fix_high_rounded),
                    label: Text(_isEnhancing ? 'Processing...' : 'Enhance Image'),
                  ),
                ),
                const SizedBox(height: 16),

                // Before/After Comparison
                if (_enhancedContrastImage != null || _enhancedBinaryImage != null)
                  _buildComparisonSection(context),

                // Enhanced Precision OCR
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                    child: CheckboxListTile(
                      value: _useEnhancedOcr,
                      onChanged: (value) {
                        setState(() => _useEnhancedOcr = value ?? false);
                      },
                      title: Text(
                        'Enhanced Precision OCR',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        'Multi-pass vision OCR on pre-processed scan',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      activeColor: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: (_isReprocessingOcr || _isEnhancing)
                        ? null
                        : _runEnhancedOcr,
                    icon: _isReprocessingOcr
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.document_scanner_rounded),
                    label: Text(
                      _isReprocessingOcr
                          ? 'Running Enhanced OCR...'
                          : 'Run Enhanced Precision OCR',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Before / After',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildImagePreview('Original', File(_document.path)),
              const SizedBox(width: 12),
              if (_enhancedContrastImage != null)
                _buildImagePreview('Contrast', _enhancedContrastImage!),
              const SizedBox(width: 12),
              if (_enhancedBinaryImage != null)
                _buildImagePreview('Binary', _enhancedBinaryImage!),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview(String label, File imageFile) {
    return Column(
      children: [
        GlassCard(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              imageFile,
              width: 120,
              height: 120,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 120,
                height: 120,
                child: Icon(Icons.broken_image_rounded, size: 32),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildExportButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool isLoading,
  }) {
    final neonColors = [
      AppColors.neonCyan,
      AppColors.neonMagenta,
      AppColors.neonPurple,
    ];
    final colorIndex = label.hashCode % neonColors.length;

    return PremiumExportButton(
      label: label,
      icon: icon,
      onPressed: onPressed ?? () {},
      isLoading: isLoading,
      useNeonBorder: true,
      neonColor: neonColors[colorIndex],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _LevelButton extends StatelessWidget {
  const _LevelButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.borderDark,
              width: isSelected ? 2 : 1,
            ),
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.2)
                : Colors.transparent,
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.primary : AppColors.textDarkSecondary,
                ),
          ),
        ),
      ),
    );
  }
}
