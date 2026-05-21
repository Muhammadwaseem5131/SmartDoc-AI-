import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/analytics_service.dart';

class ChatChartWidget extends StatefulWidget {
  const ChatChartWidget({super.key, required this.dataPoints});

  final Map<String, dynamic> dataPoints;

  @override
  State<ChatChartWidget> createState() => _ChatChartWidgetState();
}

class _ChatChartWidgetState extends State<ChatChartWidget> {
  bool _showBarChart = true;
  int? _touchedIndex;
  int _dataVersion = 0;

  @override
  void didUpdateWidget(covariant ChatChartWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataPoints.toString() != widget.dataPoints.toString()) {
      setState(() => _dataVersion++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final numericData = _extractNumericData(widget.dataPoints);
    if (numericData.length < 2) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keys = numericData.keys.toList();
    final values = numericData.values.toList();
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final total = values.fold<double>(0, (s, v) => s + v);

    final chartColors = [
      AppColors.primary,
      AppColors.accent,
      AppColors.info,
      AppColors.warning,
      Colors.pinkAccent,
      Colors.cyanAccent,
    ];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.surfaceDark.withValues(alpha: 0.6)
            : AppColors.surfaceLight.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    _showBarChart
                        ? Icons.bar_chart_rounded
                        : Icons.pie_chart_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.t('visualAnalysis'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.black26 : Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(2),
                child: Row(
                  children: [
                    _ToggleButton(
                      icon: Icons.bar_chart_rounded,
                      isActive: _showBarChart,
                      onTap: () => setState(() {
                        _showBarChart = true;
                        _touchedIndex = null;
                      }),
                    ),
                    _ToggleButton(
                      icon: Icons.pie_chart_rounded,
                      isActive: !_showBarChart,
                      onTap: () => setState(() {
                        _showBarChart = false;
                        _touchedIndex = null;
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(scale: anim, child: child),
            ),
            child: SizedBox(
              key: ValueKey<String>('$_showBarChart$_dataVersion'),
              height: 180,
              child: _showBarChart
                  ? _buildBarChart(keys, values, maxVal, chartColors, isDark)
                  : _buildPieChart(keys, values, chartColors, total),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: List.generate(keys.length, (i) {
              final color = chartColors[i % chartColors.length];
              final isSelected = _touchedIndex == i;
              return GestureDetector(
                onTap: () => _openDrillDown(
                  index: i,
                  keys: keys,
                  values: values,
                  total: total,
                  chartType: _showBarChart ? 'bar' : 'pie',
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(
                    horizontal: isSelected ? 10 : 0,
                    vertical: isSelected ? 4 : 0,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected
                        ? Border.all(color: color.withValues(alpha: 0.3))
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${keys[i]}: ${values[i].toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? color
                                  : (isDark
                                      ? AppColors.textDarkSecondary
                                      : AppColors.textLightSecondary),
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(
    List<String> keys,
    List<double> values,
    double maxVal,
    List<Color> colors,
    bool isDark,
  ) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxVal * 1.25,
        barTouchData: BarTouchData(
          enabled: true,
          touchCallback: (event, response) {
            if (event is FlTapUpEvent) {
              final idx = response?.spot?.touchedBarGroupIndex;
              if (idx != null) {
                _openDrillDown(
                  index: idx,
                  keys: keys,
                  values: values,
                  total: values.fold<double>(0, (s, v) => s + v),
                  chartType: 'bar',
                );
              }
            }
          },
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) =>
                isDark ? AppColors.surfaceDark : Colors.white,
            tooltipBorder: BorderSide(
                color: isDark ? AppColors.borderDark : AppColors.borderLight),
            getTooltipItem: (group, _, rod, __) => BarTooltipItem(
              '${keys[group.x.toInt()]}\n',
              TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              children: [
                TextSpan(
                  text: rod.toY.toStringAsFixed(0),
                  style:
                      const TextStyle(color: AppColors.primary, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= keys.length) {
                  return const SizedBox.shrink();
                }
                final text = keys[idx];
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    text.length > 8 ? '${text.substring(0, 6)}..' : text,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: _touchedIndex == idx
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: _touchedIndex == idx ? AppColors.primary : null,
                    ),
                  ),
                );
              },
            ),
          ),
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(values.length, (i) {
          final color = colors[i % colors.length];
          final isSelected = _touchedIndex == i;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.7)],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
                width: isSelected ? 22 : 18,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(6),
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: isSelected,
                  toY: maxVal * 1.25,
                  color: color.withValues(alpha: 0.08),
                ),
              ),
            ],
          );
        }),
      ),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutBack,
    );
  }

  Widget _buildPieChart(
    List<String> keys,
    List<double> values,
    List<Color> colors,
    double total,
  ) {
    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 35,
        pieTouchData: PieTouchData(
          touchCallback: (event, response) {
            if (event is FlTapUpEvent) {
              final idx = response?.touchedSection?.touchedSectionIndex;
              if (idx != null) {
                _openDrillDown(
                  index: idx,
                  keys: keys,
                  values: values,
                  total: total,
                  chartType: 'pie',
                );
              }
            }
          },
        ),
        sections: List.generate(values.length, (i) {
          final color = colors[i % colors.length];
          final isSelected = _touchedIndex == i;
          final pct = total > 0 ? (values[i] / total) * 100 : 0;
          return PieChartSectionData(
            color: color,
            value: values[i],
            title: '${pct.toStringAsFixed(0)}%',
            radius: isSelected ? 52 : 40,
            titleStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }),
      ),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutBack,
    );
  }

  Future<void> _openDrillDown({
    required int index,
    required List<String> keys,
    required List<double> values,
    required double total,
    required String chartType,
  }) async {
    if (index < 0 || index >= keys.length) return;
    setState(() => _touchedIndex = index);

    final key = keys[index];
    final value = values[index];
    final percentage = total <= 0 ? 0.0 : ((value / total) * 100);
    final rawEntry = widget.dataPoints.entries.firstWhere(
      (entry) => entry.key == key,
      orElse: () => MapEntry(key, value),
    );

    await AnalyticsService.instance.logChartInteraction(
      chartType: chartType,
      key: key,
      value: value,
    );

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n.t('rawData'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _InfoRow(
                  label: key,
                  value:
                      '${context.l10n.t('value')}: ${value.toStringAsFixed(2)}',
                ),
                _InfoRow(
                  label: context.l10n.t('share'),
                  value: '${percentage.toStringAsFixed(1)}%',
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderDark),
                  ),
                  child: Text(
                    '${rawEntry.key}: ${rawEntry.value}',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Map<String, double> _extractNumericData(Map<String, dynamic> raw) {
    final numericData = <String, double>{};
    raw.forEach((key, val) {
      if (val is num) {
        numericData[key] = val.toDouble();
      } else if (val is String) {
        final parsed = double.tryParse(val.replaceAll(RegExp(r'[^0-9.]'), ''));
        if (parsed != null) numericData[key] = parsed;
      }
    });
    return numericData;
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textDarkSecondary,
                  ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 16,
          color: isActive ? Colors.black : AppColors.textDarkSecondary,
        ),
      ),
    );
  }
}
