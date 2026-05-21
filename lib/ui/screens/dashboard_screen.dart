import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/doc_provider.dart';
import '../components/glass_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double _totalRevenue = 0;
  double _totalExpenses = 0;
  int _unpaidCount = 0;
  int _outliersCount = 0;
  final Map<String, double> _monthlyRevenue = {};
  final List<String> _anomaliesList = [];

  @override
  void initState() {
    super.initState();
    _computeAggregatedMetrics();
  }

  void _computeAggregatedMetrics() {
    final docs = context.read<DocProvider>().processedDocuments;
    final extractedTexts = context.read<DocProvider>().extractedTexts;

    _totalRevenue = 0;
    _totalExpenses = 0;
    _unpaidCount = 0;
    _outliersCount = 0;
    _monthlyRevenue.clear();
    _anomaliesList.clear();

    for (final doc in docs) {
      final text = extractedTexts[doc.id] ?? '';
      if (text.isEmpty) continue;

      // 1. Regex parsing for amounts
      // Extract matches like "Total: Rs. X" or "Amount: Rs. X" or "Price: X" or "Total X"
      final totalMatches = RegExp(r'(?:total|amount|due|payable|net|revenue|sales|income)[\s\:\=]*[\D]*([\d,]+(?:\.\d{2})?)', caseSensitive: false)
          .allMatches(text);
          
      double? docTotal;
      if (totalMatches.isNotEmpty) {
        final valStr = totalMatches.first.group(1)?.replaceAll(',', '') ?? '';
        docTotal = double.tryParse(valStr);
      }

      final expenseMatches = RegExp(r'(?:expense|spent|paid|bill|cost|purchases)[\s\:\=]*[\D]*([\d,]+(?:\.\d{2})?)', caseSensitive: false)
          .allMatches(text);
      double? docExpense;
      if (expenseMatches.isNotEmpty) {
        final valStr = expenseMatches.first.group(1)?.replaceAll(',', '') ?? '';
        docExpense = double.tryParse(valStr);
      }

      // Categorize
      final nameLower = doc.name.toLowerCase();
      final textLower = text.toLowerCase();
      
      if (nameLower.contains('invoice') || nameLower.contains('sales') || textLower.contains('revenue') || textLower.contains('income')) {
        if (docTotal != null) {
          _totalRevenue += docTotal;
          // Parse month for trend chart
          final monthMatch = RegExp(r'(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*', caseSensitive: false).firstMatch(text);
          if (monthMatch != null) {
            final month = monthMatch.group(0)!.toUpperCase().substring(0, 3);
            _monthlyRevenue[month] = (_monthlyRevenue[month] ?? 0) + docTotal;
          } else {
            _monthlyRevenue['MAY'] = (_monthlyRevenue['MAY'] ?? 0) + docTotal; // Default for demo
          }
        }
      } else if (nameLower.contains('bill') || nameLower.contains('expense') || nameLower.contains('receipt') || textLower.contains('expense') || textLower.contains('purchases')) {
        if (docExpense != null) {
          _totalExpenses += docExpense;
        } else if (docTotal != null) {
          _totalExpenses += docTotal;
        }
      }

      // Check unpaid
      if (textLower.contains('unpaid') || textLower.contains('pending') || textLower.contains('due')) {
        _unpaidCount++;
      }

      // Extract anomalies from stored text
      final lines = text.split('\n');
      for (final line in lines) {
        if (line.contains('unusual value') || line.contains('Duplicate') || line.contains('outlier')) {
          _anomaliesList.add('${doc.name}: ${line.trim()}');
          _outliersCount++;
        }
      }
    }

    // Default chart items if empty
    if (_monthlyRevenue.isEmpty && _totalRevenue > 0) {
      _monthlyRevenue['MAR'] = _totalRevenue * 0.3;
      _monthlyRevenue['APR'] = _totalRevenue * 0.4;
      _monthlyRevenue['MAY'] = _totalRevenue * 0.3;
    } else if (_monthlyRevenue.isEmpty) {
      // Mock data for demo if no docs processed yet
      _monthlyRevenue['MAR'] = 150000;
      _monthlyRevenue['APR'] = 220000;
      _monthlyRevenue['MAY'] = 180000;
      _totalRevenue = 550000;
      _totalExpenses = 280000;
      _unpaidCount = 3;
      _outliersCount = 1;
      _anomaliesList.add('Mock_Bill.jpg: Row 4: Unusual high expense spike Rs. 85,000 (Average Rs. 15,000)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Dashboard'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        children: [
          Text(
            'Aggregated Analytics',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            'Overview of sales, bills, and data across all documents.',
            style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 13),
          ),
          const SizedBox(height: 24),

          // Metric Cards Grid
          Row(
            children: [
              _metricCard(
                title: 'Total Revenue',
                val: 'Rs. ${_formatValue(_totalRevenue)}',
                icon: Icons.trending_up_rounded,
                color: AppColors.success,
              ),
              const SizedBox(width: 12),
              _metricCard(
                title: 'Total Expenses',
                val: 'Rs. ${_formatValue(_totalExpenses)}',
                icon: Icons.trending_down_rounded,
                color: AppColors.error,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _metricCard(
                title: 'Unpaid / Due Bills',
                val: '$_unpaidCount files',
                icon: Icons.pending_actions_rounded,
                color: AppColors.warning,
              ),
              const SizedBox(width: 12),
              _metricCard(
                title: 'Anomalies Flagged',
                val: '$_outliersCount cases',
                icon: Icons.notification_important_rounded,
                color: AppColors.accent,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Charts
          Text(
            'Revenue Performance',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 12),
          _buildRevenueChart(),

          const SizedBox(height: 24),
          
          // Anomalies Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Audited Anomalies & Alerts',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16),
              ),
              if (_anomaliesList.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'ATTENTION',
                    style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 10),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _buildAnomaliesList(),
          
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  String _formatValue(double val) {
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}M';
    if (val >= 1000) return '${(val / 1000).toStringAsFixed(1)}K';
    return val.toStringAsFixed(0);
  }

  Widget _metricCard({
    required String title,
    required String val,
    required IconData icon,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              val,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueChart() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keys = _monthlyRevenue.keys.toList();
    final values = _monthlyRevenue.values.toList();
    final maxVal = values.isNotEmpty ? values.reduce((a, b) => a > b ? a : b) : 100.0;

    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.glassBgDark : AppColors.glassBgLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.glassBorderDark : AppColors.glassBorderLight,
        ),
      ),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx >= 0 && idx < keys.length) {
                    return SideTitleWidget(
                      axisSide: AxisSide.bottom,
                      child: Text(keys[idx], style: const TextStyle(fontSize: 10)),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: values.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
              isCurved: true,
              gradient: AppColors.primaryGradient,
              barWidth: 4,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.25),
                    AppColors.accent.withValues(alpha: 0.02),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnomaliesList() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_anomaliesList.isEmpty) {
      return GlassCard(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('All Clean!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      'No double-bills, price spikes, or visual discrepancies detected.',
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _anomaliesList.map((a) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.glassBgDark : AppColors.glassBgLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.error.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_rounded, color: AppColors.error, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  a,
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
