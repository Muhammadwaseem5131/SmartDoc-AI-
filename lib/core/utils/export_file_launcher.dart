import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';

/// Opens or shares exported report files (Excel, Word HTML, PDF).
class ExportFileLauncher {
  static String fileName(String path) {
    final sep = Platform.pathSeparator;
    final parts = path.split(sep);
    return parts.isNotEmpty ? parts.last : path;
  }

  static Future<void> openFile(String path) async {
    final result = await OpenFile.open(path);
    if (result.type != ResultType.done) {
      throw Exception(result.message);
    }
  }

  static Future<void> shareFile(String path, {String? subject}) async {
    await Share.shareXFiles(
      [XFile(path)],
      subject: subject ?? fileName(path),
    );
  }

  static Future<void> copyPathToClipboard(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
  }

  /// Shows Open / Share / Copy path actions after a successful export.
  static Future<void> showExportActionsDialog(
    BuildContext context, {
    required String filePath,
    required String formatLabel,
  }) async {
    if (!context.mounted) return;

    final fileName = ExportFileLauncher.fileName(filePath);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$formatLabel export ready'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fileName,
              style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              filePath,
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await copyPathToClipboard(filePath);
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Path copied to clipboard')),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Copy failed: $e')),
                  );
                }
              }
            },
            child: const Text('Copy path'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await shareFile(filePath, subject: 'SmartDoc AI — $fileName');
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Share failed: $e')),
                  );
                }
              }
            },
            child: const Text('Share'),
          ),
          FilledButton.icon(
            onPressed: () async {
              try {
                await openFile(filePath);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Could not open file: $e')),
                  );
                }
              }
            },
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Open'),
          ),
        ],
      ),
    );
  }
}
