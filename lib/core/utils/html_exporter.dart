import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/message_model.dart';

class HtmlExporter {
  static Future<String> exportChatHistoryAsHtml(
      List<ChatMessage> messages) async {
    final filtered = messages.where((m) => !m.isThinking).toList();
    final created = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());
    final lastAgent = filtered.lastWhere(
      (m) => m.isAgent && m.content.trim().isNotEmpty,
      orElse: () => ChatMessage(
        id: 'none',
        content: 'No AI summary available yet.',
        role: MessageRole.system,
        createdAt: DateTime.now(),
      ),
    );

    final html = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>SmartDoc AI Report</title>
  <style>
    :root {
      --bg: #0b1220;
      --card: #111a2e;
      --muted: #95a2c3;
      --text: #e8eefc;
      --accent: #00bfa5;
      --accent2: #8b5cf6;
      --line: #22314f;
    }
    body {
      margin: 0;
      font-family: 'Segoe UI', Arial, sans-serif;
      background: radial-gradient(circle at top right, #12213e, var(--bg));
      color: var(--text);
      line-height: 1.5;
    }
    .container { max-width: 960px; margin: 0 auto; padding: 24px; }
    .card {
      background: linear-gradient(180deg, #131e34, var(--card));
      border: 1px solid var(--line);
      border-radius: 14px;
      padding: 18px;
      margin-bottom: 16px;
    }
    .title { margin: 0; font-size: 26px; font-weight: 800; }
    .sub { color: var(--muted); font-size: 13px; }
    .summary { white-space: pre-wrap; }
    .message {
      border-left: 3px solid var(--line);
      padding: 10px 12px;
      margin: 10px 0;
      border-radius: 8px;
      background: rgba(255, 255, 255, 0.02);
    }
    .message.user { border-left-color: var(--accent2); }
    .message.agent { border-left-color: var(--accent); }
    .meta { color: var(--muted); font-size: 12px; margin-bottom: 6px; }
    .chart-row { margin: 8px 0; }
    .chart-label {
      display: flex; justify-content: space-between; font-size: 12px; color: var(--muted);
    }
    .bar {
      height: 10px; border-radius: 999px; background: rgba(255,255,255,0.08); overflow: hidden;
    }
    .fill {
      height: 100%;
      background: linear-gradient(90deg, var(--accent), var(--accent2));
    }
    table {
      width: 100%;
      border-collapse: collapse;
      font-size: 13px;
    }
    th, td { border: 1px solid var(--line); padding: 8px; text-align: left; }
    th { background: rgba(255,255,255,0.03); }
    @media (max-width: 640px) {
      .container { padding: 14px; }
      .title { font-size: 22px; }
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="card">
      <h1 class="title">SmartDoc AI Analytics Report</h1>
      <div class="sub">Generated on $created</div>
    </div>

    <div class="card">
      <h2>Report Summary</h2>
      <div class="summary">${_escape(lastAgent.content.length > 600 ? '${lastAgent.content.substring(0, 600)}...' : lastAgent.content)}</div>
    </div>

    <div class="card">
      <h2>Conversation Transcript</h2>
      ${filtered.map(_buildMessageHtml).join('\n')}
    </div>

    ${_buildChartSections(filtered)}
  </div>
</body>
</html>
''';

    final dir = await getApplicationDocumentsDirectory();
    final path =
        '${dir.path}/smartdoc_report_${DateTime.now().millisecondsSinceEpoch}.html';
    await File(path).writeAsString(html);
    return path;
  }

  static String _buildMessageHtml(ChatMessage msg) {
    final role = msg.isUser ? 'user' : 'agent';
    final label = msg.isUser ? 'You' : 'SmartDoc AI';
    final time = DateFormat('HH:mm').format(msg.createdAt);
    return '''
<div class="message $role">
  <div class="meta">$label • $time</div>
  <div>${_escape(msg.content)}</div>
</div>
''';
  }

  static String _buildChartSections(List<ChatMessage> messages) {
    final withData = messages
        .where((m) => m.dataPoints != null && m.dataPoints!.isNotEmpty)
        .toList();
    if (withData.isEmpty) return '';

    final buffer = StringBuffer('<div class="card"><h2>Visual Data</h2>');
    for (final message in withData) {
      final numeric = _numericData(message.dataPoints!);
      if (numeric.isEmpty) continue;
      final maxVal = numeric.values.reduce((a, b) => a > b ? a : b);

      buffer.writeln(
          '<h3>${_escape(message.content.length > 70 ? '${message.content.substring(0, 70)}...' : message.content)}</h3>');
      for (final entry in numeric.entries) {
        final width = maxVal <= 0 ? 0 : (entry.value / maxVal) * 100;
        buffer.writeln('''
<div class="chart-row">
  <div class="chart-label"><span>${_escape(entry.key)}</span><span>${entry.value.toStringAsFixed(2)}</span></div>
  <div class="bar"><div class="fill" style="width: ${width.toStringAsFixed(1)}%"></div></div>
</div>
''');
      }

      buffer.writeln(
          '<table><thead><tr><th>Key</th><th>Value</th></tr></thead><tbody>');
      for (final entry in message.dataPoints!.entries) {
        buffer.writeln(
          '<tr><td>${_escape(entry.key)}</td><td>${_escape(entry.value.toString())}</td></tr>',
        );
      }
      buffer.writeln('</tbody></table><br/>');
    }
    buffer.writeln('</div>');
    return buffer.toString();
  }

  static Map<String, double> _numericData(Map<String, dynamic> raw) {
    final out = <String, double>{};
    raw.forEach((k, v) {
      if (v is num) {
        out[k] = v.toDouble();
      } else if (v is String) {
        final parsed = double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), ''));
        if (parsed != null) out[k] = parsed;
      }
    });
    return out;
  }

  static String _escape(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;')
        .replaceAll('\n', '<br/>');
  }
}
