import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/document_model.dart';
import '../../models/table_model.dart';
import '../../providers/doc_provider.dart';
import '../../services/data_analysis_service.dart';
import '../components/glass_card.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  final List<DocumentModel> documents;

  const AnalyticsDashboardScreen({
    super.key,
    required this.documents,
  });

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  _DashboardMetrics _metrics = _DashboardMetrics(
    totalFiles: 0,
    totalAmount: 0,
    totalExpenses: 0,
    avgDocValue: 0,
    categoryBreakdown: {},
    monthlySpending: {},
    auditConfidence: 50,
    anomalies: [],
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _metrics = _computeMetrics();
  }

  _DashboardMetrics _computeMetrics() {
    final docs = widget.documents;
    final extractedTexts = context.read<DocProvider>().extractedTexts;

    double totalAmount = 0;
    double totalExpenses = 0;
    int totalFiles = docs.length;
    final Map<String, double> categoryBreakdown = {};
    final Map<String, double> monthlySpending = {};
    final List<AnomalyItem> anomalies = [];
    int auditConfidence = 85;

    for (final doc in docs) {
      final text = extractedTexts[doc.id] ?? '';

      // Parse amounts
      final totalMatches = RegExp(
        r'(?:total|amount|due|payable|net|revenue|sales|income)[\s\:\=]*[\D]*([\d,]+(?:\.\d{2})?)',
        caseSensitive: false,
      ).allMatches(text);

      if (totalMatches.isNotEmpty) {
        final valStr = totalMatches.first.group(1)?.replaceAll(',', '') ?? '';
        final parsed = double.tryParse(valStr);
        if (parsed != null) totalAmount += parsed;
      }

      final expenseMatches = RegExp(
        r'(?:expense|spent|paid|bill|cost|purchases)[\s\:\=]*[\D]*([\d,]+(?:\.\d{2})?)',
        caseSensitive: false,
      ).allMatches(text);

      if (expenseMatches.isNotEmpty) {
        final valStr = expenseMatches.first.group(1)?.replaceAll(',', '') ?? '';
        final parsed = double.tryParse(valStr);
        if (parsed != null) totalExpenses += parsed;
      }

      // Categorize by document type and name
      final nameLower = doc.name.toLowerCase();
      final textLower = text.toLowerCase();
      String category = 'Other';

      if (nameLower.contains('invoice') ||
          nameLower.contains('sales') ||
          textLower.contains('revenue')) {
        category = 'Revenue';
      } else if (nameLower.contains('bill') ||
          nameLower.contains('expense') ||
          nameLower.contains('receipt')) {
        category = 'Expenses';
      } else if (nameLower.contains('receipt') || nameLower.contains('payment')) {
        category = 'Payments';
      } else if (doc.type == DocumentType.excel ||
          doc.type == DocumentType.csv) {
        category = 'Data';
      }

      final amount = totalMatches.isNotEmpty
          ? double.tryParse(
              (totalMatches.first.group(1) ?? '0').replaceAll(',', ''))
          : 0.0;
      if (amount != null && amount > 0) {
        categoryBreakdown[category] =
            (categoryBreakdown[category] ?? 0) + amount;
      }

      // Monthly spending
      final monthMatch = RegExp(
        r'(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*',
        caseSensitive: false,
      ).firstMatch(text);
      final month = monthMatch != null
          ? monthMatch.group(0)!.toUpperCase().substring(0, 3)
          : 'MAY';
      if (amount != null && amount > 0) {
        monthlySpending[month] = (monthlySpending[month] ?? 0) + amount;
      }

      // Deterministic audit anomalies (math / FBR / Zakat)
      if (text.trim().isNotEmpty) {
        final audit = DataAnalysisService.auditDocumentText(text);
        for (final issue in audit.mathDiscrepancies.take(3)) {
          anomalies.add(AnomalyItem(
            title: 'Math Discrepancy',
            description: '${doc.name}: ${issue.length > 80 ? '${issue.substring(0, 80)}...' : issue}',
            severity: 'critical',
            icon: Icons.calculate_rounded,
          ));
        }
        for (final flag in audit.taxComplianceFlags.where((f) => f.contains('⚠'))) {
          anomalies.add(AnomalyItem(
            title: 'FBR Tax Flag',
            description: '${doc.name}: ${flag.length > 80 ? '${flag.substring(0, 80)}...' : flag}',
            severity: flag.contains('CRITICAL') ? 'critical' : 'high',
            icon: Icons.account_balance_rounded,
          ));
        }
        for (final flag in audit.zakatFlags.where((f) => f.contains('⚠'))) {
          anomalies.add(AnomalyItem(
            title: 'Zakat Compliance',
            description: '${doc.name}: $flag',
            severity: 'medium',
            icon: Icons.mosque_rounded,
          ));
        }
        if (!audit.isMathCorrect || !audit.isTaxCompliant) {
          auditConfidence -= 8;
        }
      }

      // Table-level outliers & duplicates
      final tables = TableModel.parseMarkdown(text);
      for (final table in tables) {
        final analysis = DataAnalysisService.analyzeTable(table);
        for (final a in analysis.anomalies.take(2)) {
          anomalies.add(AnomalyItem(
            title: 'Data Anomaly',
            description: '${doc.name}: $a',
            severity: 'medium',
            icon: Icons.insights_rounded,
          ));
        }
      }

      // Heuristic flags
      if (amount != null && amount > 10000) {
        anomalies.add(AnomalyItem(
          title: 'Large Amount',
          description: doc.name,
          severity: 'high',
          icon: Icons.trending_up_rounded,
        ));
      }
      if (text.toLowerCase().contains('duplicate') ||
          text.toLowerCase().contains('copy')) {
        anomalies.add(AnomalyItem(
          title: 'Duplicate Detected',
          description: doc.name,
          severity: 'medium',
          icon: Icons.copy_rounded,
        ));
      }
      if (text.toLowerCase().contains('fraud') ||
          text.toLowerCase().contains('suspicious')) {
        anomalies.add(AnomalyItem(
          title: 'Suspicious Pattern',
          description: doc.name,
          severity: 'critical',
          icon: Icons.warning_rounded,
        ));
      }
    }

    if (anomalies.isNotEmpty) {
      auditConfidence = (auditConfidence - (anomalies.length * 4)).clamp(35, 100);
    }
    if (totalFiles == 0) auditConfidence = 50;

    final avgDocValue = totalFiles > 0 ? totalAmount / totalFiles : 0.0;

    return _DashboardMetrics(
      totalFiles: totalFiles,
      totalAmount: totalAmount,
      totalExpenses: totalExpenses,
      avgDocValue: avgDocValue,
      categoryBreakdown: categoryBreakdown,
      monthlySpending: monthlySpending,
      auditConfidence: auditConfidence,
      anomalies: anomalies,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Header
          SliverAppBar(
            expandedHeight: 100,
            floating: false,
            pinned: true,
            backgroundColor:
                (isDark ? AppColors.bgDark : AppColors.bgLight)
                    .withValues(alpha: 0.92),
            flexibleSpace: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.only(left: 20, bottom: 14),
                  title: Text(
                    'AI Analytics & Audits',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontSize: 20,
                        ),
                  ),
                ),
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          // Content
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // File Statistics Card
                _FileStatsCard(metrics: _metrics)
                    .animate()
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.1),
                const SizedBox(height: 20),

                // Audit Confidence Gauge
                _AuditGaugeCard(metrics: _metrics)
                    .animate(delay: 100.ms)
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: 0.1),
                const SizedBox(height: 20),

                // Expense Distribution Pie Chart
                if (_metrics.categoryBreakdown.isNotEmpty)
                  _ExpenseDistributionCard(metrics: _metrics)
                      .animate(delay: 200.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.1),
                const SizedBox(height: 20),

                // Monthly Spending Bar Chart
                if (_metrics.monthlySpending.isNotEmpty)
                  _MonthlySpendingCard(metrics: _metrics)
                      .animate(delay: 300.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.1),
                const SizedBox(height: 20),

                // Anomalies Feed
                if (_metrics.anomalies.isNotEmpty)
                  _AnomaliesFeedCard(metrics: _metrics)
                      .animate(delay: 400.ms)
                      .fadeIn(duration: 400.ms)
                      .slideY(begin: 0.1),

                const SizedBox(height: 30),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// File Statistics Card
class _FileStatsCard extends StatelessWidget {
  final _DashboardMetrics metrics;

  const _FileStatsCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.15),
            AppColors.accent.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'File Statistics',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.analytics_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _StatValue(
                        value: '${metrics.totalFiles}',
                        label: 'Total Files',
                        color: AppColors.primary,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 50,
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                    Expanded(
                      child: _StatValue(
                        value:
                            'Rs.${(metrics.totalAmount / 1000).toStringAsFixed(1)}K',
                        label: 'Total Amount',
                        color: AppColors.success,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 50,
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                    Expanded(
                      child: _StatValue(
                        value:
                            'Rs.${(metrics.avgDocValue / 1000).toStringAsFixed(1)}K',
                        label: 'Avg Value',
                        color: AppColors.info,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatValue extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _StatValue({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}

// Audit Confidence Gauge
class _AuditGaugeCard extends StatelessWidget {
  final _DashboardMetrics metrics;

  const _AuditGaugeCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confidence = metrics.auditConfidence.toDouble();

    Color gaugeColor;
    Color accentColor;
    if (confidence >= 80) {
      gaugeColor = AppColors.success;
      accentColor = AppColors.neonGreen;
    } else if (confidence >= 60) {
      gaugeColor = AppColors.warning;
      accentColor = AppColors.neonMagenta;
    } else {
      gaugeColor = AppColors.error;
      accentColor = AppColors.neonCyan;
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            gaugeColor.withValues(alpha: 0.15),
            gaugeColor.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.5),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.15),
            blurRadius: 24,
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'Audit Confidence',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                ),
                const SizedBox(height: 24),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 160,
                      height: 160,
                      child: CircularProgressIndicator(
                        value: confidence / 100,
                        strokeWidth: 12,
                        backgroundColor:
                            isDark ? AppColors.borderDark : AppColors.borderLight,
                        valueColor: AlwaysStoppedAnimation(gaugeColor),
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          '${confidence.toInt()}%',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                color: gaugeColor,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Healthy',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Expense Distribution Pie Chart
class _ExpenseDistributionCard extends StatefulWidget {
  final _DashboardMetrics metrics;

  const _ExpenseDistributionCard({required this.metrics});

  @override
  State<_ExpenseDistributionCard> createState() =>
      _ExpenseDistributionCardState();
}

class _ExpenseDistributionCardState extends State<_ExpenseDistributionCard> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sections = widget.metrics.categoryBreakdown.entries
        .toList()
        .asMap()
        .entries
        .map((e) {
      final index = e.key;
      final entry = e.value;
      final colors = [
        AppColors.primary,
        AppColors.accent,
        AppColors.success,
        AppColors.warning,
        AppColors.info,
      ];

      return PieChartSectionData(
        color: colors[index % colors.length],
        value: entry.value,
        title: '${(entry.value / widget.metrics.totalAmount * 100).toStringAsFixed(0)}%',
        radius: _touchedIndex == index ? 140 : 120,
        titleStyle: TextStyle(
          fontSize: _touchedIndex == index ? 14 : 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    }).toList();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.15),
            AppColors.accent.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Expense Distribution by Category',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 280,
                  child: PieChart(
                    PieChartData(
                      sections: sections,
                      centerSpaceRadius: 0,
                      sectionsSpace: 2,
                      pieTouchData: PieTouchData(
                        touchCallback: (FlTouchEvent event, pieTouchResponse) {
                          setState(() {
                            if (pieTouchResponse == null ||
                                pieTouchResponse.touchedSection == null) {
                              _touchedIndex = -1;
                              return;
                            }
                            _touchedIndex =
                                pieTouchResponse.touchedSection!.touchedSectionIndex;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: widget.metrics.categoryBreakdown.entries
                      .toList()
                      .asMap()
                      .entries
                      .map((e) {
                    final index = e.key;
                    final entry = e.value;
                    final colors = [
                      AppColors.primary,
                      AppColors.accent,
                      AppColors.success,
                      AppColors.warning,
                      AppColors.info,
                    ];
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: colors[index % colors.length],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${entry.key}: Rs.${(entry.value / 1000).toStringAsFixed(1)}K',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Monthly Spending Bar Chart
class _MonthlySpendingCard extends StatelessWidget {
  final _DashboardMetrics metrics;

  const _MonthlySpendingCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final months = _getMonthOrder();
    final data = <BarChartGroupData>[];

    for (int i = 0; i < months.length; i++) {
      final value = metrics.monthlySpending[months[i]] ?? 0.0;
      data.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: value,
              color: AppColors.primary,
              width: 16,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
            ),
          ],
        ),
      );
    }

    final maxY = metrics.monthlySpending.values.isEmpty
        ? 1000.0
        : metrics.monthlySpending.values.reduce((a, b) => a > b ? a : b) * 1.1;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.15),
            AppColors.accent.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Spending Trend',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 240,
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) =>
                              Colors.blueGrey.withValues(alpha: 0.8),
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            return BarTooltipItem(
                              'Rs.${(rod.toY / 1000).toStringAsFixed(1)}K',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: maxY / 4,
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= 0 &&
                                  value.toInt() < months.length) {
                                return Text(
                                  months[value.toInt()],
                                  style:
                                      Theme.of(context).textTheme.labelSmall,
                                );
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                'Rs.${(value / 1000).toStringAsFixed(0)}K',
                                style: Theme.of(context).textTheme.labelSmall,
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: data,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<String> _getMonthOrder() {
    return [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];
  }
}

// Anomalies Feed
class _AnomaliesFeedCard extends StatelessWidget {
  final _DashboardMetrics metrics;

  const _AnomaliesFeedCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            AppColors.error.withValues(alpha: 0.15),
            AppColors.warning.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Anomalies & Flags',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${metrics.anomalies.length}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: metrics.anomalies.length,
                  separatorBuilder: (_, __) => Divider(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    height: 16,
                  ),
                  itemBuilder: (_, index) {
                    final anomaly = metrics.anomalies[index];
                    Color severityColor;
                    String severityLabel;

                    switch (anomaly.severity) {
                      case 'critical':
                        severityColor = AppColors.error;
                        severityLabel = 'Critical';
                        break;
                      case 'high':
                        severityColor = AppColors.warning;
                        severityLabel = 'High';
                        break;
                      default:
                        severityColor = const Color(0xFFFFA500);
                        severityLabel = 'Medium';
                    }

                    return Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: severityColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            anomaly.icon,
                            color: severityColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                anomaly.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                anomaly.description,
                                style:
                                    Theme.of(context).textTheme.labelSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: severityColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            severityLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: severityColor,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Data models
class _DashboardMetrics {
  final int totalFiles;
  final double totalAmount;
  final double totalExpenses;
  final double avgDocValue;
  final Map<String, double> categoryBreakdown;
  final Map<String, double> monthlySpending;
  final int auditConfidence;
  final List<AnomalyItem> anomalies;

  _DashboardMetrics({
    required this.totalFiles,
    required this.totalAmount,
    required this.totalExpenses,
    required this.avgDocValue,
    required this.categoryBreakdown,
    required this.monthlySpending,
    required this.auditConfidence,
    required this.anomalies,
  });
}

class AnomalyItem {
  final String title;
  final String description;
  final String severity; // 'critical', 'high', 'medium'
  final IconData icon;

  AnomalyItem({
    required this.title,
    required this.description,
    required this.severity,
    required this.icon,
  });
}
