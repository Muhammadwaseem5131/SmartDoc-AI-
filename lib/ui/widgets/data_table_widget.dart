import 'package:flutter/material.dart';
import '../../models/table_model.dart';
import '../../core/theme/app_theme.dart';

class DataTableWidget extends StatefulWidget {
  final TableModel table;

  const DataTableWidget({super.key, required this.table});

  @override
  State<DataTableWidget> createState() => _DataTableWidgetState();
}

class _DataTableWidgetState extends State<DataTableWidget> {
  int? _sortColumnIndex;
  bool _isAscending = true;
  late List<List<String>> _rows;

  @override
  void initState() {
    super.initState();
    _rows = List.from(widget.table.rows);
  }

  void _sort(int columnIndex) {
    if (columnIndex >= widget.table.headers.length) return;

    setState(() {
      if (_sortColumnIndex == columnIndex) {
        _isAscending = !_isAscending;
      } else {
        _sortColumnIndex = columnIndex;
        _isAscending = true;
      }

      _rows.sort((rowA, rowB) {
        if (columnIndex >= rowA.length || columnIndex >= rowB.length) return 0;
        final cellA = rowA[columnIndex].replaceAll(RegExp(r'[^\d\.\-]'), '');
        final cellB = rowB[columnIndex].replaceAll(RegExp(r'[^\d\.\-]'), '');
        
        final valA = double.tryParse(cellA);
        final valB = double.tryParse(cellB);

        if (valA != null && valB != null) {
          return _isAscending ? valA.compareTo(valB) : valB.compareTo(valA);
        }
        
        return _isAscending 
            ? rowA[columnIndex].compareTo(rowB[columnIndex])
            : rowB[columnIndex].compareTo(rowA[columnIndex]);
      });
    });
  }

  Color _getCellColor(String text) {
    final clean = text.replaceAll(RegExp(r'[^\d\.\-]'), '');
    final val = double.tryParse(clean);
    if (val != null) {
      if (val < 0 || text.toLowerCase().contains('unpaid') || text.toLowerCase().contains('pending')) {
        return AppColors.error.withValues(alpha: 0.15);
      }
      if (val > 0 && (text.toLowerCase().contains('paid') || text.toLowerCase().contains('received') || text.toLowerCase().contains('total'))) {
        return AppColors.success.withValues(alpha: 0.15);
      }
    }
    return Colors.transparent;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.table.headers.isEmpty || widget.table.rows.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.glassBgDark : AppColors.glassBgLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.glassBorderDark : AppColors.glassBorderLight,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.table.title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  widget.table.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                ),
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: DataTable(
                sortColumnIndex: _sortColumnIndex,
                sortAscending: _isAscending,
                headingRowColor: WidgetStateProperty.all(
                  isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                ),
                columns: widget.table.headers.asMap().entries.map((e) {
                  return DataColumn(
                    label: Text(
                      e.value,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onSort: (_, __) => _sort(e.key),
                  );
                }).toList(),
                rows: _rows.map((row) {
                  return DataRow(
                    cells: row.map((cell) {
                      final cellBg = _getCellColor(cell);
                      return DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          decoration: BoxDecoration(
                            color: cellBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(cell),
                        ),
                      );
                    }).toList(),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
