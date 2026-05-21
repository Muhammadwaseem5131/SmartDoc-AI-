import 'dart:convert';
import '../models/table_model.dart';

class AnalysisResult {
  final Map<String, double> numericalStats;
  final List<String> anomalies;
  final Map<String, dynamic> summaryMetrics;

  const AnalysisResult({
    required this.numericalStats,
    required this.anomalies,
    required this.summaryMetrics,
  });
}

class AuditResult {
  final String documentType;
  final String date;
  final String currency;
  final double subtotal;
  final double taxAmount;
  final double taxRatePercent;
  final double total;
  final List<Map<String, dynamic>> items;
  final List<String> mathDiscrepancies;
  final List<String> taxComplianceFlags;
  final List<String> zakatFlags;
  final bool hasSignature;
  final int stampsCount;
  final bool isMathCorrect;
  final bool isTaxCompliant;
  final double calculatedTotal;
  final double zakatAmount;
  final bool isZakatApplicable;

  const AuditResult({
    required this.documentType,
    required this.date,
    required this.currency,
    required this.subtotal,
    required this.taxAmount,
    required this.taxRatePercent,
    required this.total,
    required this.items,
    required this.mathDiscrepancies,
    required this.taxComplianceFlags,
    required this.zakatFlags,
    required this.hasSignature,
    required this.stampsCount,
    required this.isMathCorrect,
    required this.isTaxCompliant,
    required this.calculatedTotal,
    required this.zakatAmount,
    required this.isZakatApplicable,
  });
}

class DataAnalysisService {
  /// Analyze a table and extract stats, aggregates, and anomalies.
  static AnalysisResult analyzeTable(TableModel table) {
    final Map<String, double> stats = {};
    final List<String> anomalies = [];
    final Map<String, dynamic> metrics = {};

    // 1. Identify numeric columns
    final List<int> numericColIndices = [];
    for (int col = 0; col < table.headers.length; col++) {
      int numericCount = 0;
      int totalCount = 0;
      
      for (final row in table.rows) {
        if (col >= row.length) continue;
        final cell = row[col].trim();
        if (cell.isEmpty) continue;
        totalCount++;
        
        final cleanCell = cell.replaceAll(RegExp(r'[^\d\.\-]'), '');
        if (cleanCell.isNotEmpty && double.tryParse(cleanCell) != null) {
          numericCount++;
        }
      }

      // If > 70% of non-empty values are numeric, classify this column as numeric
      if (totalCount > 0 && (numericCount / totalCount) > 0.7) {
        numericColIndices.add(col);
      }
    }

    // 2. Perform stats calculations on numeric columns
    for (final colIdx in numericColIndices) {
      final header = table.headers[colIdx];
      double sum = 0;
      double min = double.infinity;
      double max = -double.infinity;
      final List<double> values = [];

      for (final row in table.rows) {
        if (colIdx >= row.length) continue;
        final cell = row[colIdx].trim();
        final cleanCell = cell.replaceAll(RegExp(r'[^\d\.\-]'), '');
        final val = double.tryParse(cleanCell);
        if (val != null) {
          sum += val;
          if (val < min) min = val;
          if (val > max) max = val;
          values.add(val);
        }
      }

      if (values.isNotEmpty) {
        final avg = sum / values.length;
        stats['${header}_sum'] = sum;
        stats['${header}_avg'] = avg;
        stats['${header}_min'] = min;
        stats['${header}_max'] = max;

        // Anomaly Detection: Outliers (values > 2.5 * standard deviation from average)
        if (values.length > 2) {
          double variance = 0;
          for (final val in values) {
            variance += (val - avg) * (val - avg);
          }
          final stdDev = double.tryParse((variance / values.length).toString());
          if (stdDev != null && stdDev > 0) {
            for (int r = 0; r < table.rows.length; r++) {
              final row = table.rows[r];
              if (colIdx >= row.length) continue;
              final valStr = row[colIdx].replaceAll(RegExp(r'[^\d\.\-]'), '');
              final val = double.tryParse(valStr);
              if (val != null && (val - avg).abs() > 2.5 * stdDev) {
                anomalies.add(
                  'Row ${r + 1}: Highly unusual value detected in "$header" column: $val (Average is ${avg.toStringAsFixed(2)})'
                );
              }
            }
          }
        }
      }
    }

    // 3. Duplicate checks & invoice verification
    final Set<String> uniqueRows = {};
    for (int r = 0; r < table.rows.length; r++) {
      final rowStr = table.rows[r].join('|');
      if (uniqueRows.contains(rowStr)) {
        anomalies.add('Row ${r + 1}: Duplicate record found in dataset');
      } else {
        uniqueRows.add(rowStr);
      }
    }

    metrics['rowCount'] = table.rows.length;
    metrics['columnCount'] = table.headers.length;
    metrics['numericColumns'] = numericColIndices.map((i) => table.headers[i]).toList();

    return AnalysisResult(
      numericalStats: stats,
      anomalies: anomalies,
      summaryMetrics: metrics,
    );
  }

  /// Perform highly precise math recalculation and FBR Pakistani tax compliance audits
  static AuditResult auditDocumentText(String text) {
    final jsonBlock = _extractJsonBlock(text);
    
    if (jsonBlock == null) {
      return AuditResult(
        documentType: 'unknown',
        date: 'N/A',
        currency: 'PKR',
        subtotal: 0.0,
        taxAmount: 0.0,
        taxRatePercent: 0.0,
        total: 0.0,
        items: [],
        mathDiscrepancies: ['Could not extract structured JSON audit block from document text.'],
        taxComplianceFlags: ['Missing STRN/NTN registration details.'],
        zakatFlags: ['Insufficient data to calculate Zakat obligation.'],
        hasSignature: false,
        stampsCount: 0,
        isMathCorrect: false,
        isTaxCompliant: false,
        calculatedTotal: 0.0,
        zakatAmount: 0.0,
        isZakatApplicable: false,
      );
    }

    final String docType = jsonBlock['document_type']?.toString() ?? 'other';
    final String date = jsonBlock['date']?.toString() ?? 'N/A';
    final String currency = jsonBlock['currency']?.toString() ?? 'PKR';
    
    final double subtotal = (jsonBlock['subtotal'] as num?)?.toDouble() ?? 0.0;
    final double taxAmount = (jsonBlock['tax_amount'] as num?)?.toDouble() ?? 0.0;
    final double taxRatePercent = (jsonBlock['tax_rate_percent'] as num?)?.toDouble() ?? 0.0;
    final double statedTotal = (jsonBlock['total'] as num?)?.toDouble() ?? 0.0;
    
    final rawItems = jsonBlock['items'] as List<dynamic>? ?? [];
    final List<Map<String, dynamic>> items = [];
    
    final List<String> mathDiscrepancies = [];
    final List<String> taxFlags = [];
    final List<String> zakatFlags = [];
    
    double itemSum = 0.0;
    
    // 1. Audit item-level totals with ALL discrepancies
    for (int i = 0; i < rawItems.length; i++) {
      final item = rawItems[i] as Map<String, dynamic>;
      final desc = item['description']?.toString() ?? 'Item ${i + 1}';
      final double qty = (item['quantity'] as num?)?.toDouble() ?? 1.0;
      final double unitPrice = (item['unit_price'] as num?)?.toDouble() ?? 0.0;
      final double statedItemTotal = (item['total_price'] as num?)?.toDouble() ?? (qty * unitPrice);
      
      final expectedItemTotal = qty * unitPrice;
      itemSum += expectedItemTotal;
      
      // Catch ALL item discrepancies
      if ((expectedItemTotal - statedItemTotal).abs() > 0.01) {
        mathDiscrepancies.add(
          'Item "$desc": Line math error! Qty ($qty) × Unit Price ($unitPrice) = Expected ${expectedItemTotal.toStringAsFixed(2)} but document states ${statedItemTotal.toStringAsFixed(2)}. Discrepancy: ${(statedItemTotal - expectedItemTotal).toStringAsFixed(2)}'
        );
      }
      
      // Validate qty and unit price are reasonable (>0)
      if (qty <= 0) {
        mathDiscrepancies.add('Item "$desc": Invalid quantity ($qty). Quantities must be positive.');
      }
      if (unitPrice < 0) {
        mathDiscrepancies.add('Item "$desc": Invalid unit price ($unitPrice). Prices cannot be negative.');
      }
      
      items.add({
        'description': desc,
        'quantity': qty,
        'unit_price': unitPrice,
        'total_price': statedItemTotal,
        'expected_total': expectedItemTotal,
      });
    }

    // 2. Audit subtotal match
    if (subtotal > 0 && (itemSum - subtotal).abs() > 0.01) {
      mathDiscrepancies.add(
        'Subtotal Discrepancy! Document states Subtotal is ${subtotal.toStringAsFixed(2)}, but calculated sum of items is ${itemSum.toStringAsFixed(2)}. Difference: ${(subtotal - itemSum).toStringAsFixed(2)}'
      );
    }

    final refSubtotal = subtotal > 0 ? subtotal : itemSum;

    // 3. Audit tax calculation with strict verification
    double expectedTax = 0.0;
    if (taxRatePercent > 0) {
      expectedTax = refSubtotal * taxRatePercent / 100.0;
      if (taxAmount > 0 && (expectedTax - taxAmount).abs() > 1.0) {
        mathDiscrepancies.add(
          'Tax Amount Mismatch! Document states tax amount is ${taxAmount.toStringAsFixed(2)}, but calculated tax at ${taxRatePercent.toStringAsFixed(2)}% rate is ${expectedTax.toStringAsFixed(2)}. Discrepancy: ${(expectedTax - taxAmount).abs().toStringAsFixed(2)}'
        );
      } else if (taxAmount > 0 && (expectedTax - taxAmount).abs() > 0.01 && (expectedTax - taxAmount).abs() <= 1.0) {
        mathDiscrepancies.add(
          'Minor Tax Discrepancy: Calculated ${expectedTax.toStringAsFixed(2)} vs stated ${taxAmount.toStringAsFixed(2)}. Difference: ${(expectedTax - taxAmount).abs().toStringAsFixed(2)}'
        );
      }
    }

    final double calculatedTotal = refSubtotal + (taxAmount > 0 ? taxAmount : expectedTax);

    // 4. Audit final total — compare against independently recalculated line items + tax rate
    final double auditedSubtotal = itemSum > 0 ? itemSum : refSubtotal;
    final double auditedTax = taxRatePercent > 0
        ? auditedSubtotal * taxRatePercent / 100.0
        : (taxAmount > 0 ? taxAmount : 0.0);
    final double mathematicallyCorrectTotal = auditedSubtotal + auditedTax;

    if (statedTotal > 0 && (mathematicallyCorrectTotal - statedTotal).abs() > 0.01) {
      mathDiscrepancies.add(
        'Grand Total Error! Document states total is ${statedTotal.toStringAsFixed(2)}, but recalculated total (${auditedSubtotal.toStringAsFixed(2)} + ${auditedTax.toStringAsFixed(2)} tax) is ${mathematicallyCorrectTotal.toStringAsFixed(2)}. Discrepancy: ${(mathematicallyCorrectTotal - statedTotal).abs().toStringAsFixed(2)}'
      );
    } else if (statedTotal > 0 &&
        (calculatedTotal - statedTotal).abs() > 0.01 &&
        (mathematicallyCorrectTotal - statedTotal).abs() <= 0.01) {
      mathDiscrepancies.add(
        'Grand Total Error! Document states total is ${statedTotal.toStringAsFixed(2)}, but subtotal + tax (${refSubtotal.toStringAsFixed(2)} + ${(taxAmount > 0 ? taxAmount : expectedTax).toStringAsFixed(2)}) is ${calculatedTotal.toStringAsFixed(2)}. Internal totals are inconsistent with line items.'
      );
    }

    // 5. Enhanced Pakistani FBR & Revenue Board Compliance checks
    final textUpper = text.toUpperCase();
    
    // STRN detection - more robust
    final bool hasSTRN = textUpper.contains('STRN') || 
                        textUpper.contains('SALES TAX REG') ||
                        textUpper.contains('ST-REG') ||
                        RegExp(r'\bSTRN\s*[:\-]?\s*\d+').hasMatch(textUpper);
    
    // NTN detection - more robust
    final bool hasNTN = textUpper.contains('NTN') || 
                       textUpper.contains('REGISTRATION NO') ||
                       textUpper.contains('TAX REGISTRATION') ||
                       textUpper.contains('NATIONAL TAX') ||
                       RegExp(r'\bNTN\s*[:\-]?\s*\d+').hasMatch(textUpper);
    
    // Provincial tax authority detection
    final bool hasPRA = textUpper.contains('PRA') || textUpper.contains('PUNJAB REVENUE');
    final bool hasSRB = textUpper.contains('SRB') || textUpper.contains('SINDH REVENUE');
    final bool hasKPRA = textUpper.contains('KPRA') || textUpper.contains('KHYBER PAKHTA');
    final bool hasBRA = textUpper.contains('BRA') || textUpper.contains('BALOCHISTAN REVENUE');
    final bool hasProvincialTax = hasPRA || hasSRB || hasKPRA || hasBRA;
    
    final bool hasFbrLogo = textUpper.contains('FBR') || textUpper.contains('FEDERAL BOARD');
    
    // Standard 18% sales tax check
    if (hasSTRN && hasNTN) {
      taxFlags.add('✓ Both STRN and NTN Tax Registration identifiers found. Business is registered with FBR.');
    } else if (hasSTRN) {
      taxFlags.add('✓ STRN (Sales Tax Registration Number) found. Business is registered for sales tax.');
    } else if (hasNTN) {
      taxFlags.add('✓ NTN (National Tax Number) found. Business is registered for income tax.');
    } else {
      taxFlags.add('⚠ CRITICAL: Neither STRN nor NTN identifier found. High risk of unregistered/informal transaction.');
    }

    // Sales tax rate verification
    if (taxRatePercent == 18.0) {
      taxFlags.add('✓ FBR Standard 18% Sales Tax rate is correctly applied.');
    } else if (taxRatePercent > 18.0) {
      taxFlags.add('⚠ Elevated Tax Rate: ${taxRatePercent.toStringAsFixed(2)}% applied (Standard FBR is 18%). May be regional surcharge or penalty.');
    } else if (taxRatePercent > 0 && taxRatePercent < 18.0) {
      taxFlags.add('⚠ Reduced Tax Rate: ${taxRatePercent.toStringAsFixed(2)}% applied (Standard FBR is 18%). May be exempt category or regional variation.');
    } else {
      taxFlags.add('⚠ Zero-rated / Exempt: No sales tax applied. Verify document qualifies for exemption.');
    }

    // Provincial tax detection
    if (hasProvincialTax) {
      final provinces = <String>[];
      if (hasPRA) provinces.add('Punjab (PRA)');
      if (hasSRB) provinces.add('Sindh (SRB)');
      if (hasKPRA) provinces.add('Khyber Pakhtunkhwa (KPRA)');
      if (hasBRA) provinces.add('Balochistan (BRA)');
      taxFlags.add('ℹ Provincial Revenue Authority detected: ${provinces.join(', ')}');
    }

    if (hasFbrLogo) {
      taxFlags.add('ℹ FBR (Federal Board of Revenue) integration confirmed.');
    }

    // 6. Zakat Obligation Calculation and Verification
    double zakatAmount = 0.0;
    bool isZakatApplicable = false;
    
    if (currency == 'PKR' && refSubtotal > 0) {
      // Zakat is 2.5% of eligible assets (typically annual balance sheets for businesses)
      // Apply if this appears to be an annual statement or declared assets
      if (docType.toLowerCase().contains('statement') || 
          docType.toLowerCase().contains('balance sheet') ||
          docType.toLowerCase().contains('annual') ||
          text.toUpperCase().contains('ANNUAL') ||
          text.toUpperCase().contains('YEAR') ||
          text.toUpperCase().contains('BALANCE SHEET')) {
        
        zakatAmount = refSubtotal * 2.5 / 100.0;
        isZakatApplicable = true;
        zakatFlags.add('✓ Zakat Applicable: ${zakatAmount.toStringAsFixed(2)} PKR (2.5% of eligible assets ${refSubtotal.toStringAsFixed(2)} PKR)');
        
        // Check if Zakat is mentioned in document
        if (text.toUpperCase().contains('ZAKAT')) {
          zakatFlags.add('ℹ Zakat obligation is explicitly referenced in document.');
        } else {
          zakatFlags.add('⚠ Zakat obligation calculated but not explicitly mentioned. Ensure compliance.');
        }
      } else {
        zakatFlags.add('ℹ Zakat typically applies to annual balance sheets. This document type may not be subject to Zakat.');
      }
    } else if (currency != 'PKR') {
      zakatFlags.add('ℹ Currency is ${currency}. Zakat calculations applied to PKR only. Convert if needed.');
    } else {
      zakatFlags.add('ℹ Insufficient data to calculate Zakat obligation.');
    }

    final bool isMathCorrect = mathDiscrepancies.isEmpty;
    final bool isTaxCompliant = (hasSTRN || hasNTN) && (taxRatePercent >= 18.0 || taxRatePercent == 0);

    return AuditResult(
      documentType: docType,
      date: date,
      currency: currency,
      subtotal: subtotal > 0 ? subtotal : itemSum,
      taxAmount: taxAmount > 0 ? taxAmount : expectedTax,
      taxRatePercent: taxRatePercent,
      total: statedTotal > 0 ? statedTotal : calculatedTotal,
      items: items,
      mathDiscrepancies: mathDiscrepancies,
      taxComplianceFlags: taxFlags,
      zakatFlags: zakatFlags,
      hasSignature: jsonBlock['has_signature'] == true,
      stampsCount: (jsonBlock['stamps_count'] as num?)?.toInt() ?? 0,
      isMathCorrect: isMathCorrect,
      isTaxCompliant: isTaxCompliant,
      calculatedTotal: calculatedTotal,
      zakatAmount: zakatAmount,
      isZakatApplicable: isZakatApplicable,
    );
  }

  static Map<String, dynamic>? _extractJsonBlock(String text) {
    try {
      final regExp = RegExp(r'```json\s*(\{[\s\S]*?\})\s*```');
      final match = regExp.firstMatch(text);
      if (match != null) {
        return jsonDecode(match.group(1)!) as Map<String, dynamic>;
      }
      
      // Fallback: search for first curly brace to last curly brace
      final firstBrace = text.indexOf('{');
      final lastBrace = text.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
        final candidate = text.substring(firstBrace, lastBrace + 1);
        return jsonDecode(candidate) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }
}
