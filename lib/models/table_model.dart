class TableModel {
  final List<String> headers;
  final List<List<String>> rows;
  final String title;

  const TableModel({
    required this.headers,
    required this.rows,
    this.title = '',
  });

  Map<String, dynamic> toJson() => {
        'headers': headers,
        'rows': rows,
        'title': title,
      };

  factory TableModel.fromJson(Map<String, dynamic> json) {
    return TableModel(
      headers: List<String>.from(json['headers'] as List? ?? []),
      rows: (json['rows'] as List? ?? [])
          .map((row) => List<String>.from(row as List? ?? []))
          .toList(),
      title: json['title'] as String? ?? '',
    );
  }

  /// Parse tables from a markdown string.
  static List<TableModel> parseMarkdown(String markdown) {
    final List<TableModel> tables = [];
    final lines = markdown.split('\n');
    
    List<String> currentHeaders = [];
    List<List<String>> currentRows = [];
    bool inTable = false;
    String tableTitle = '';

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      
      // Look for a table title above it
      if (!inTable && line.startsWith('###') || line.startsWith('**') || line.startsWith('Table:')) {
        tableTitle = line.replaceAll(RegExp(r'[#\*]'), '').trim();
      }

      if (line.startsWith('|') && line.endsWith('|')) {
        final cells = line.split('|')
            .map((c) => c.trim())
            .where((c) => c.isNotEmpty || (line.indexOf('|') == line.lastIndexOf('|'))) // Keep empty cells if they are inner
            .toList();
        
        // Remove empty first and last cells if split produces them
        if (cells.isNotEmpty && line.startsWith('|') && cells.first.isEmpty) {
          cells.removeAt(0);
        }
        if (cells.isNotEmpty && line.endsWith('|') && cells.last.isEmpty) {
          cells.removeLast();
        }

        if (cells.isEmpty) continue;

        // Skip separator line e.g., |---|---|
        if (cells.every((c) => c.contains('---') || c.contains(':---') || c.contains('---:'))) {
          continue;
        }

        if (!inTable) {
          inTable = true;
          currentHeaders = cells;
          currentRows = [];
        } else {
          currentRows.add(cells);
        }
      } else {
        if (inTable) {
          if (currentHeaders.isNotEmpty && currentRows.isNotEmpty) {
            tables.add(TableModel(
              headers: currentHeaders,
              rows: currentRows,
              title: tableTitle,
            ));
          }
          inTable = false;
          currentHeaders = [];
          currentRows = [];
          tableTitle = '';
        }
      }
    }

    // Add remaining table if any
    if (inTable && currentHeaders.isNotEmpty && currentRows.isNotEmpty) {
      tables.add(TableModel(
        headers: currentHeaders,
        rows: currentRows,
        title: tableTitle,
      ));
    }

    return tables;
  }
}
