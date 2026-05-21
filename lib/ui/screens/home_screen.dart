import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/document_model.dart';
import '../../providers/doc_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/analytics_service.dart';
import '../../services/data_analysis_service.dart';
import '../../services/biometric_service.dart';
import '../components/glass_card.dart';
import '../components/gradient_button.dart';
import '../widgets/document_card.dart';
import 'analytics_dashboard_screen.dart';
import 'chat_screen.dart';
import 'document_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _uploading = false;
  bool _authChecking = true;
  bool _docsUnlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ensureDocumentsUnlocked();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _ensureDocumentsUnlocked(forceRecheck: true);
    }
  }

  Future<void> _ensureDocumentsUnlocked({bool forceRecheck = false}) async {
    if (!mounted) return;
    if (!forceRecheck && !_authChecking && _docsUnlocked) return;

    setState(() => _authChecking = true);
    final enabled = await BiometricService.instance.isEnabled();
    final available = await BiometricService.instance.isAvailable();

    if (!enabled || !available) {
      if (mounted) {
        setState(() {
          _docsUnlocked = true;
          _authChecking = false;
        });
      }
      return;
    }

    final ok = await BiometricService.instance.authenticate(
      reason: 'Authenticate to access your documents',
    );
    if (!mounted) return;
    setState(() {
      _docsUnlocked = ok;
      _authChecking = false;
    });
  }

  Future<void> _pickFile() async {
    setState(() => _uploading = true);
    final success = await context.read<DocProvider>().pickAndAddDocument();
    setState(() => _uploading = false);

    if (success) {
      await AnalyticsService.instance.logEvent('document_upload');
      return;
    }

    if (!mounted) return;
    final err = context.read<DocProvider>().errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.read<DocProvider>().clearError();
    }
  }

  Future<void> _confirmDelete(DocumentModel doc) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.t('deleteDocument')),
        content: Text(l10n.t('removeDocumentQ', params: {'name': doc.name})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(l10n.t('delete')),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      await context.read<DocProvider>().deleteDocument(doc.id);
      await AnalyticsService.instance.logEvent('document_delete');
    }
  }

  Future<void> _openDocument(DocumentModel doc) async {
    await _ensureDocumentsUnlocked(forceRecheck: true);
    if (!_docsUnlocked || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DocumentDetailScreen(document: doc)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final docs = context.watch<DocProvider>().documents;

    return Scaffold(
      body: _authChecking
          ? const Center(child: CircularProgressIndicator())
          : !_docsUnlocked
              ? _DocsLockedState(onUnlock: _ensureDocumentsUnlocked)
              : CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 130,
                      floating: false,
                      pinned: true,
                      backgroundColor:
                          (isDark ? AppColors.bgDark : AppColors.bgLight)
                              .withValues(alpha: 0.92),
                      flexibleSpace: ClipRect(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: FlexibleSpaceBar(
                            titlePadding:
                                const EdgeInsets.only(left: 20, bottom: 14),
                            title: ShaderMask(
                              shaderCallback: (r) =>
                                  AppColors.primaryGradient.createShader(r),
                              child: Text(
                                l10n.t('appName'),
                                style: Theme.of(context)
                                    .textTheme
                                    .displayMedium
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontSize: 22,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      actions: [
                        IconButton(
                          icon: Icon(
                            isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                          ),
                          onPressed: () =>
                              context.read<ThemeProvider>().toggleTheme(),
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings_rounded),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(
                          [
                            Row(
                              children: [
                                _StatChip(
                                  icon: Icons.folder_rounded,
                                  label: '${docs.length}',
                                  sub: l10n.t('documents'),
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                const _StatChip(
                                  icon: Icons.auto_awesome_rounded,
                                  label: 'Gemini',
                                  sub: '1.5 Pro',
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 10),
                                _StatChip(
                                  icon: Icons.language_rounded,
                                  label: 'EN+UR',
                                  sub: l10n.t('language'),
                                  color: const Color(0xFF3B82F6),
                                ),
                              ],
                            ).animate().fadeIn(duration: 400.ms),
                            const SizedBox(height: 22),
                            _UploadCard(
                              uploading: _uploading,
                              onTap: _pickFile,
                            )
                                .animate(delay: 80.ms)
                                .fadeIn(duration: 400.ms)
                                .slideY(begin: 0.15),
                            const SizedBox(height: 20),
                            if (docs.isNotEmpty) ...[
                              GradientButton(
                                label: l10n.t('askAboutDocuments'),
                                icon: Icons.chat_bubble_rounded,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ChatScreen(),
                                  ),
                                ),
                              ).animate(delay: 120.ms).fadeIn(duration: 400.ms),
                              const SizedBox(height: 12),
                              _AnalyticsCard(documents: docs)
                                  .animate(delay: 150.ms)
                                  .fadeIn(duration: 400.ms),
                              const SizedBox(height: 24),
                            ],
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l10n.t('yourDocuments'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                if (docs.isNotEmpty)
                                  Text(
                                    '${docs.length} file${docs.length == 1 ? '' : 's'}',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (docs.isEmpty)
                              _EmptyState()
                            else
                              ...docs.asMap().entries.map(
                                    (e) => DocumentCard(
                                      document: e.value,
                                      onTap: () => _openDocument(e.value),
                                      onDelete: () => _confirmDelete(e.value),
                                    )
                                        .animate(
                                          delay: Duration(
                                            milliseconds: 60 * e.key,
                                          ),
                                        )
                                        .fadeIn(duration: 300.ms)
                                        .slideX(begin: 0.05),
                                  ),
                            const SizedBox(height: 80),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
      floatingActionButton: (!_docsUnlocked || docs.isEmpty)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatScreen()),
              ),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.black,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(
                l10n.t('askAi'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ).animate().scale(
                delay: 300.ms,
                duration: 400.ms,
                curve: Curves.elasticOut,
              ),
    );
  }
}

class _DocsLockedState extends StatelessWidget {
  const _DocsLockedState({required this.onUnlock});

  final Future<void> Function({bool forceRecheck}) onUnlock;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_rounded,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: 14),
              Text(
                context.l10n.t('securedWithBiometrics'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.t('authDocsMessage'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => onUnlock(forceRecheck: true),
                icon: const Icon(Icons.fingerprint_rounded),
                label: Text(context.l10n.t('touchToAuthenticate')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            Text(
              sub,
              style: Theme.of(context).textTheme.labelSmall,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({required this.uploading, required this.onTap});

  final bool uploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GestureDetector(
      onTap: uploading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.35),
            width: 1.5,
          ),
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.08),
              AppColors.accent.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            uploading
                ? const CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2.5,
                  )
                : Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.upload_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
            const SizedBox(height: 14),
            Text(
              uploading ? l10n.t('processing') : l10n.t('uploadDocument'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 5),
            Text(
              'PDF • Excel • JPG / PNG',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 3),
            Text(
              l10n.t('max20mb'),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 70,
              color: AppColors.textDarkSecondary.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.t('noDocuments'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.textDarkSecondary,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.t('uploadToStart'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({required this.documents});

  final List<DocumentModel> documents;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Compute quick metrics
    int anomaliesCount = 0;
    int documentsAnalyzed = documents.length;
    final extractedTexts = context.read<DocProvider>().extractedTexts;

    for (final doc in documents) {
      final text = extractedTexts[doc.id] ?? '';
      if (text.trim().isEmpty) continue;

      final audit = DataAnalysisService.auditDocumentText(text);
      if (!audit.isMathCorrect ||
          audit.mathDiscrepancies.isNotEmpty ||
          audit.taxComplianceFlags.any((f) => f.contains('⚠'))) {
        anomaliesCount++;
        continue;
      }

      if (text.toLowerCase().contains('fraud') ||
          text.toLowerCase().contains('suspicious') ||
          text.toLowerCase().contains('duplicate')) {
        anomaliesCount++;
      }
    }

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AnalyticsDashboardScreen(documents: documents),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              AppColors.accent.withValues(alpha: 0.12),
              AppColors.primary.withValues(alpha: 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.1),
              blurRadius: 16,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.accent,
                    AppColors.accent.withValues(alpha: 0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.4),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Icon(
                Icons.analytics_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Analytics & Audits',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$documentsAnalyzed docs • $anomaliesCount anomalies',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? AppColors.textDarkSecondary
                              : AppColors.textLightSecondary,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.accent,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
