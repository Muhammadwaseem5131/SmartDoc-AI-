import 'package:flutter_test/flutter_test.dart';
import 'package:smartdoc_ai/services/data_analysis_service.dart';
import 'dart:convert';

void main() {
  group('Phase 2 - Deterministic Auditing Tests', () {
    
    test('Audit detects ALL 4 math errors in intentional error test case', () {
      // Test data with intentional errors
      final jsonData = {
        'document_type': 'invoice',
        'date': '2026-05-20',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Item A',
            'quantity': 2,
            'unit_price': 100,
            'total_price': 300 // ERROR: should be 200
          },
          {
            'description': 'Item B',
            'quantity': 3,
            'unit_price': 50,
            'total_price': 150 // correct
          }
        ],
        'subtotal': 500, // ERROR: should be 350 (200+150)
        'tax_amount': 50, // ERROR: should be 63 (18% of 350)
        'tax_rate_percent': 18,
        'total': 550 // ERROR: should be 413 (350+63)
      };

      final jsonString = jsonEncode(jsonData);
      final text = '```json\n$jsonString\n```';

      final result = DataAnalysisService.auditDocumentText(text);

      // Verify all 4 errors are detected
      print('\n=== AUDIT RESULT ===');
      print('Math Correct: ${result.isMathCorrect}');
      print('Math Discrepancies Found: ${result.mathDiscrepancies.length}');
      for (int i = 0; i < result.mathDiscrepancies.length; i++) {
        print('  ${i + 1}. ${result.mathDiscrepancies[i]}');
      }

      expect(result.mathDiscrepancies.length, greaterThanOrEqualTo(4),
          reason: 'Should detect at least 4 math errors');
      expect(result.isMathCorrect, false);

      // Check for specific error types
      final errorMessages = result.mathDiscrepancies.join(' ').toUpperCase();
      
      expect(errorMessages.contains('ITEM') && errorMessages.contains('LINE MATH'),
          true, reason: 'Should detect item-level error');
      
      expect(errorMessages.contains('SUBTOTAL'),
          true, reason: 'Should detect subtotal error');
      
      expect(errorMessages.contains('TAX'),
          true, reason: 'Should detect tax error');
      
      expect(errorMessages.contains('GRAND TOTAL'),
          true, reason: 'Should detect grand total error');
    });

    test('Audit correctly validates correct invoice (no false positives)', () {
      final jsonData = {
        'document_type': 'invoice',
        'date': '2026-05-20',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Item A',
            'quantity': 2,
            'unit_price': 100,
            'total_price': 200 // correct: 2 × 100 = 200
          },
          {
            'description': 'Item B',
            'quantity': 3,
            'unit_price': 50,
            'total_price': 150 // correct: 3 × 50 = 150
          }
        ],
        'subtotal': 350, // correct: 200 + 150 = 350
        'tax_amount': 63, // correct: 18% of 350 = 63
        'tax_rate_percent': 18,
        'total': 413 // correct: 350 + 63 = 413
      };

      final jsonString = jsonEncode(jsonData);
      final text = '```json\n$jsonString\n```';

      final result = DataAnalysisService.auditDocumentText(text);

      print('\n=== CORRECT INVOICE AUDIT ===');
      print('Math Correct: ${result.isMathCorrect}');
      print('Math Discrepancies: ${result.mathDiscrepancies.length}');

      expect(result.isMathCorrect, true,
          reason: 'Correct invoice should have no math discrepancies');
      expect(result.mathDiscrepancies.length, 0,
          reason: 'No errors should be detected');
    });

    test('FBR Compliance Detection - STRN and NTN identifiers', () {
      final jsonData = {
        'document_type': 'invoice',
        'date': '2026-05-20',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Item A',
            'quantity': 1,
            'unit_price': 100,
            'total_price': 100
          }
        ],
        'subtotal': 100,
        'tax_amount': 18,
        'tax_rate_percent': 18,
        'total': 118
      };

      final jsonString = jsonEncode(jsonData);
      final textWithCompliance =
          'STRN: 1234567-8\nNTN: 1234567-8\n```json\n$jsonString\n```';

      final result = DataAnalysisService.auditDocumentText(textWithCompliance);

      print('\n=== FBR COMPLIANCE AUDIT ===');
      print('Tax Compliance Flags: ${result.taxComplianceFlags.length}');
      for (int i = 0; i < result.taxComplianceFlags.length; i++) {
        print('  ${i + 1}. ${result.taxComplianceFlags[i]}');
      }

      final flagText = result.taxComplianceFlags.join(' ').toUpperCase();
      expect(flagText.contains('STRN'), true,
          reason: 'Should detect STRN registration');
      expect(flagText.contains('NTN'), true,
          reason: 'Should detect NTN registration');
      expect(flagText.contains('18%'), true,
          reason: 'Should verify 18% standard tax rate');
    });

    test('Provincial Authority Detection - PRA, SRB, KPRA, BRA', () {
      final jsonData = {
        'document_type': 'invoice',
        'date': '2026-05-20',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Item',
            'quantity': 1,
            'unit_price': 100,
            'total_price': 100
          }
        ],
        'subtotal': 100,
        'tax_amount': 18,
        'tax_rate_percent': 18,
        'total': 118
      };

      final jsonString = jsonEncode(jsonData);
      final textWithPRA =
          'PRA - Punjab Revenue Authority\nSTRN: 123\n```json\n$jsonString\n```';
      final textWithSRB =
          'SRB - Sindh Revenue Board\nNTN: 123\n```json\n$jsonString\n```';
      final textWithKPRA =
          'KPRA - Khyber Pakhtunkhwa Revenue Authority\n```json\n$jsonString\n```';
      final textWithBRA =
          'BRA - Balochistan Revenue Authority\n```json\n$jsonString\n```';

      for (final testText in [textWithPRA, textWithSRB, textWithKPRA, textWithBRA]) {
        final result = DataAnalysisService.auditDocumentText(testText);
        final flagText = result.taxComplianceFlags.join(' ').toUpperCase();
        expect(
            flagText.contains('PROVINCIAL') ||
                flagText.contains('PUNJAB') ||
                flagText.contains('SINDH') ||
                flagText.contains('KHYBER') ||
                flagText.contains('BALOCHISTAN'),
            true,
            reason: 'Should detect provincial authority');
      }

      print('\n=== PROVINCIAL AUTHORITY DETECTION ===');
      print('✓ PRA (Punjab) detection works');
      print('✓ SRB (Sindh) detection works');
      print('✓ KPRA (Khyber Pakhtunkhwa) detection works');
      print('✓ BRA (Balochistan) detection works');
    });

    test('Zakat Calculation for Annual Statements', () {
      final jsonData = {
        'document_type': 'annual balance sheet',
        'date': '2026-12-31',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Total Assets',
            'quantity': 1,
            'unit_price': 100000,
            'total_price': 100000
          }
        ],
        'subtotal': 100000,
        'tax_amount': 0,
        'tax_rate_percent': 0,
        'total': 100000
      };

      final jsonString = jsonEncode(jsonData);
      final text = '```json\n$jsonString\n```';

      final result = DataAnalysisService.auditDocumentText(text);

      print('\n=== ZAKAT CALCULATION AUDIT ===');
      print('Zakat Applicable: ${result.isZakatApplicable}');
      print('Zakat Amount: ${result.zakatAmount}');
      print('Zakat Flags:');
      for (int i = 0; i < result.zakatFlags.length; i++) {
        print('  ${i + 1}. ${result.zakatFlags[i]}');
      }

      expect(result.isZakatApplicable, true,
          reason: 'Annual balance sheet should have Zakat applicable');
      expect(result.zakatAmount, 2500.0,
          reason: 'Zakat should be 2.5% of 100,000 = 2,500');

      final zakatText = result.zakatFlags.join(' ').toUpperCase();
      expect(zakatText.contains('ZAKAT'), true);
      expect(zakatText.contains('2.5%'), true);
    });

    test('Zakat Flags Missing Zakat Notice', () {
      final jsonData = {
        'document_type': 'annual balance sheet',
        'date': '2026-12-31',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Total Assets',
            'quantity': 1,
            'unit_price': 50000,
            'total_price': 50000
          }
        ],
        'subtotal': 50000,
        'tax_amount': 0,
        'tax_rate_percent': 0,
        'total': 50000
      };

      final jsonString = jsonEncode(jsonData);
      final text = '```json\n$jsonString\n```'; // No mention of Zakat

      final result = DataAnalysisService.auditDocumentText(text);

      print('\n=== ZAKAT MISSING NOTICE ===');
      print('Zakat Flags:');
      for (int i = 0; i < result.zakatFlags.length; i++) {
        print('  ${i + 1}. ${result.zakatFlags[i]}');
      }

      final zakatText = result.zakatFlags.join(' ').toUpperCase();
      expect(
          zakatText.contains('NOT EXPLICITLY MENTIONED') ||
              zakatText.contains('ENSURE COMPLIANCE'),
          true,
          reason: 'Should warn if Zakat is not explicitly mentioned');
    });

    test('Tax Rate Validation - Non-standard rates flagged', () {
      // Test with 15% (non-standard)
      final jsonData15 = {
        'document_type': 'invoice',
        'date': '2026-05-20',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Item',
            'quantity': 1,
            'unit_price': 100,
            'total_price': 100
          }
        ],
        'subtotal': 100,
        'tax_amount': 15,
        'tax_rate_percent': 15, // Non-standard
        'total': 115
      };

      final jsonString15 = jsonEncode(jsonData15);
      final text15 = '```json\n$jsonString15\n```';

      final result15 = DataAnalysisService.auditDocumentText(text15);

      print('\n=== TAX RATE VALIDATION ===');
      print('Non-standard 15% rate flags:');
      for (int i = 0; i < result15.taxComplianceFlags.length; i++) {
        print('  ${i + 1}. ${result15.taxComplianceFlags[i]}');
      }

      final flagText = result15.taxComplianceFlags.join(' ').toUpperCase();
      expect(flagText.contains('REDUCED') || flagText.contains('15%'), true,
          reason: 'Should flag non-standard tax rate');
    });

    test('Missing JSON Block Handling', () {
      final textWithoutJson = 'This is just plain text with no JSON block.';

      final result = DataAnalysisService.auditDocumentText(textWithoutJson);

      print('\n=== MISSING JSON BLOCK HANDLING ===');
      print('Document Type: ${result.documentType}');
      print('Math Correct: ${result.isMathCorrect}');
      print('Math Discrepancies:');
      for (int i = 0; i < result.mathDiscrepancies.length; i++) {
        print('  ${i + 1}. ${result.mathDiscrepancies[i]}');
      }

      expect(result.documentType, 'unknown');
      expect(result.isMathCorrect, false);
      expect(result.mathDiscrepancies.isNotEmpty, true);
    });

    test('Item-level quantity and price validation', () {
      final jsonData = {
        'document_type': 'invoice',
        'date': '2026-05-20',
        'currency': 'PKR',
        'items': [
          {
            'description': 'Invalid Item',
            'quantity': -5, // Negative quantity
            'unit_price': 100,
            'total_price': 500
          }
        ],
        'subtotal': 500,
        'tax_amount': 90,
        'tax_rate_percent': 18,
        'total': 590
      };

      final jsonString = jsonEncode(jsonData);
      final text = '```json\n$jsonString\n```';

      final result = DataAnalysisService.auditDocumentText(text);

      print('\n=== ITEM VALIDATION ===');
      print('Math Discrepancies:');
      for (int i = 0; i < result.mathDiscrepancies.length; i++) {
        print('  ${i + 1}. ${result.mathDiscrepancies[i]}');
      }

      final errorText = result.mathDiscrepancies.join(' ').toUpperCase();
      expect(errorText.contains('INVALID') || errorText.contains('QUANTITY'),
          true,
          reason: 'Should flag invalid quantities');
    });
  });
}
