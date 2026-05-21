import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../models/table_model.dart';
import '../../core/theme/app_theme.dart';

class ChartWidget extends StatefulWidget {
  final TableModel table;

  const ChartWidget({super.key, required this.table});

  @override
  State<ChartWidget> createState() => _ChartWidgetState();
}

class _ChartWidgetState extends State<ChartWidget> {
  int _chartType = 0; // 0 = Bar, 1 = Line, 2 = Pie
  late List<String> _labels;
  late List<double> _values;
  String _labelHeader = '';
  String _valueHeader = '';

  @override
  void initState() {
    super.initState();
    _parseChartData();
  }

  void _parseChartData() {
    _labels = [];
    _values = [];

    if (widget.table.headers.length < 2 || widget.table.rows.isEmpty) return;

    // Find the first column (labels) and the first numeric column (values)
    _labelHeader = widget.table.headers.first;
    
    int valColIdx = -1;
    for (int col = 1; col < widget.table.headers.length; col++) {
      int numericCount = 0;
      for (final row in widget.table.rows) {
        if (col >= row.length) continue;
        final cell = row[col].replaceAll(RegExp(r'[^\d\.\-]'), '');
        if (cell.isNotEmpty && double.tryParse(cell) != null) {
          numericCount++;
        }
      }
      if (numericCount > 0) {
        valColIdx = col;
        _valueHeader = widget.table.headers[col];
        break;
      }
    }

    if (valColIdx == -1) return; // No numeric column found for values

    // Limit to top 8 items for visual clarity on charts
    final limit = widget.table.rows.length > 8 ? 8 : widget.table.rows.length;
    for (int i = 0; i < limit; i++) {
      final row = widget.table.rows[i];
      if (row.isEmpty) continue;
      
      final label = row.first;
      final valStr = valColIdx < row.length ? row[valColIdx].replaceAll(RegExp(r'[^\d\.\-]'), '') : '';
      final val = double.tryParse(valStr);
      
      if (val != null) {
        _labels.add(label);
        _values.add(val);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_labels.isEmpty || _values.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.glassBgDark : AppColors.glassBgLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.glassBorderDark : AppColors.glassBorderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_valueHeader by $_labelHeader',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Visual analysis of extracted data',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              // Chart Type Selector
              Row(
                children: [
                  _chartTab(0, Icons.bar_chart_rounded),
                  _chartTab(1, Icons.show_chart_rounded),
                  _chartTab(2, Icons.pie_chart_rounded),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 220,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _buildChart(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chartTab(int type, IconData icon) {
    final active = _chartType == type;
    return GestureDetector(
      onTap: () => setState(() => _chartType = type),
      child: Container(
        padding: const EdgeInsets.all(8),
        margin: const EdgeInsets.only(left: 4),
        decoration: BoxDecoration(
          color: active 
              ? AppColors.primary 
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
          color: active ? Colors.black : (Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54),
        ),
      ),
    );
  }

  Widget _buildChart() {
    switch (_chartType) {
      case 0:
        return _barChart();
      case 1:
        return _lineChart();
      case 2:
      default:
        return _pieChart();
    }
  }

  Widget _barChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: _values.reduce((a, b) => a > b ? a : b) * 1.15,
        barTouchData: BarTouchData(enabled: true),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx >= 0 && idx < _labels.length) {
                  final label = _labels[idx];
                  return SideTitleWidget(
                    axisSide: AxisSide.bottom,
                    child: Text(
                      label.length > 5 ? '${label.substring(0, 5)}..' : label,
                      style: const TextStyle(fontSize: 10),
                    ),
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
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: _values.asMap().entries.map((e) {
          return BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value,
                gradient: AppColors.primaryGradient,
                width: 16,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _lineChart() {
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx >= 0 && idx < _labels.length) {
                  final label = _labels[idx];
                  return SideTitleWidget(
                    axisSide: AxisSide.bottom,
                    child: Text(
                      label.length > 5 ? '${label.substring(0, 5)}..' : label,
                      style: const TextStyle(fontSize: 10),
                    ),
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
            spots: _values.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
            isCurved: true,
            gradient: AppColors.primaryGradient,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.3),
                  AppColors.accent.withValues(alpha: 0.05),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pieChart() {
    final total = _values.reduce((a, b) => a + b);
    if (total == 0) return const SizedBox.shrink();

    final List<Color> colors = [
      AppColors.primary,
      AppColors.accent,
      const Color(0xFF3B82F6),
      const Color(0xFFF59E0B),
      const Color(0xFFEC4899),
      const Color(0xFF10B981),
      const Color(0xFF8B5CF6),
      const Color(0xFF64748B),
    ];

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: _values.asMap().entries.map((e) {
                final pct = (e.value / total) * 100;
                return PieChartSectionData(
                  color: colors[e.key % colors.length],
                  value: e.value,
                  title: '${pct.toStringAsFixed(0)}%',
                  radius: 50,
                  titleStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        // Legend
        Expanded(
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _labels.length,
            itemBuilder: (context, i) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colors[i % colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _labels[i],
                        style: const TextStyle(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
