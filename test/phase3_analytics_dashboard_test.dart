import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartdoc_ai/core/theme/app_theme.dart';
import 'package:smartdoc_ai/l10n/app_localizations.dart';
import 'package:smartdoc_ai/models/document_model.dart';
import 'package:smartdoc_ai/providers/doc_provider.dart';
import 'package:smartdoc_ai/providers/theme_provider.dart';
import 'package:smartdoc_ai/ui/screens/analytics_dashboard_screen.dart';

import 'fakes/fake_doc_provider.dart';
import 'fakes/fake_theme_provider.dart';

void main() {
  group('Phase 3 - Analytics Dashboard', () {
    late FakeDocProvider fakeDocProvider;
    late FakeThemeProvider fakeThemeProvider;

    setUp(() {
      fakeDocProvider = FakeDocProvider();
      fakeThemeProvider = FakeThemeProvider();
    });

    List<DocumentModel> sampleDocuments() {
      return [
        DocumentModel(
          id: 'invoice-001',
          name: 'Invoice_May2024.pdf',
          path: '/path/invoice.pdf',
          type: DocumentType.pdf,
          sizeBytes: 245000,
          uploadedAt: DateTime(2024, 5, 15),
          isProcessed: true,
          extractedText: '''
Invoice #INV-2024-001
Date: May 15, 2024
Total Amount Due: 7670
Revenue: 7670
```json
{"document_type":"invoice","date":"2024-05-15","currency":"PKR","items":[{"description":"Item A","quantity":2,"unit_price":100,"total_price":300}],"subtotal":500,"tax_amount":50,"tax_rate_percent":18,"total":550}
```
''',
        ),
        DocumentModel(
          id: 'receipt-001',
          name: 'Receipt_May2024.pdf',
          path: '/path/receipt.pdf',
          type: DocumentType.pdf,
          sizeBytes: 125000,
          uploadedAt: DateTime(2024, 5, 18),
          isProcessed: true,
          extractedText: '''
Receipt #REC-2024-001
Date: May 18, 2024
Total Paid: 3950
Expense: 3950
''',
        ),
        DocumentModel(
          id: 'statement-001',
          name: 'Bank_Statement_May.xlsx',
          path: '/path/statement.xlsx',
          type: DocumentType.excel,
          sizeBytes: 156000,
          uploadedAt: DateTime(2024, 5, 20),
          isProcessed: true,
          extractedText: '''
Statement Date: May 2024
Closing Balance: 65500
duplicate entry noted
''',
        ),
      ];
    }

    Future<void> pumpDashboard(
      WidgetTester tester,
      List<DocumentModel> documents,
    ) async {
      fakeDocProvider.setExtractedTexts({
        for (final d in documents) d.id: d.extractedText ?? '',
      });

      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<DocProvider>.value(value: fakeDocProvider),
            ChangeNotifierProvider<ThemeProvider>.value(
              value: fakeThemeProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: AnalyticsDashboardScreen(documents: documents),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('dashboard loads with title and scaffold', (tester) async {
      final documents = sampleDocuments();
      await pumpDashboard(tester, documents);

      expect(find.byType(AnalyticsDashboardScreen), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.text('AI Analytics & Audits'), findsOneWidget);
    });

    testWidgets('file statistics card shows three documents', (tester) async {
      await pumpDashboard(tester, sampleDocuments());

      expect(find.text('File Statistics'), findsOneWidget);
      expect(find.text('Total Files'), findsOneWidget);
      expect(find.text('3'), findsWidgets);
    });

    testWidgets('audit confidence gauge is visible', (tester) async {
      await pumpDashboard(tester, sampleDocuments());

      expect(find.text('Audit Confidence'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('expense distribution pie chart renders', (tester) async {
      await pumpDashboard(tester, sampleDocuments());

      expect(
        find.text('Expense Distribution by Category'),
        findsOneWidget,
      );
    });

    testWidgets('monthly spending bar chart renders', (tester) async {
      await pumpDashboard(tester, sampleDocuments());

      final scrollable = find.descendant(
        of: find.byType(AnalyticsDashboardScreen),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Monthly Spending Trend'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('Monthly Spending Trend'), findsOneWidget);
    });

    testWidgets('anomalies feed lists audit and heuristic flags', (tester) async {
      await pumpDashboard(tester, sampleDocuments());

      final scrollable = find.descendant(
        of: find.byType(AnalyticsDashboardScreen),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Anomalies & Flags'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('Anomalies & Flags'), findsOneWidget);
      expect(find.text('Math Discrepancy'), findsWidgets);
      expect(find.text('Duplicate Detected'), findsOneWidget);
    });

    testWidgets('back button pops the dashboard', (tester) async {
      final documents = sampleDocuments();
      fakeDocProvider.setExtractedTexts({
        for (final d in documents) d.id: d.extractedText ?? '',
      });

      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<DocProvider>.value(value: fakeDocProvider),
            ChangeNotifierProvider<ThemeProvider>.value(
              value: fakeThemeProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    key: const Key('open_dashboard'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AnalyticsDashboardScreen(documents: documents),
                      ),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_dashboard')));
      await tester.pumpAndSettle();

      expect(find.byType(AnalyticsDashboardScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(AnalyticsDashboardScreen), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });
}
