// lib/core/utils/export_utils.dart
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../domain/entities/expense.dart';
import '../constants/app_constants.dart';
import 'app_utils.dart';

class ExportUtils {
  /// Export expenses as CSV and share/save the file.
  static Future<void> exportToCsv(List<Expense> expenses) async {
    final List<List<dynamic>> rows = [
      ['Date', 'Category', 'Amount', 'Note', 'Currency', 'Sync Status'],
    ];

    for (final e in expenses) {
      final cat = ExpenseCategories.fromId(e.categoryId);
      rows.add([
        formatDateFull(e.date),
        cat.label,
        e.amount,
        e.note ?? '',
        AppConstants.defaultCurrency,
        e.isSynced ? 'Synced' : 'Local Only',
      ]);
    }

    final String csvData = const ListToCsvConverter().convert(rows);

    if (kIsWeb) {
      // For Web, we share as a string or use a web downloader (simplified as share for now)
      await Share.share(csvData, subject: 'BudgetWise Expense Export');
    } else {
      // For Mobile/Desktop, save to file then share
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/expenses_export_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(path);
      await file.writeAsString(csvData);
      
      await Share.shareXFiles(
        [XFile(path)],
        subject: 'BudgetWise Expense Export',
      );
    }
  }

  /// Export summary report as PDF.
  static Future<void> exportToPdf(List<Expense> expenses, double totalSpent) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('BudgetWise Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.Text(formatDateShort(DateTime.now())),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text('Total Expenses: ${formatCurrency(totalSpent)}', style: pw.TextStyle(fontSize: 18, color: PdfColors.green)),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Category', 'Amount', 'Note'],
            data: expenses.map((e) => [
              formatDateShort(e.date),
              ExpenseCategories.fromId(e.categoryId).label,
              formatCurrency(e.amount),
              e.note ?? '',
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );

    if (kIsWeb) {
      // Web handle (simplified as share or download)
      final bytes = await pdf.save();
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'application/pdf', name: 'report.pdf')],
        subject: 'BudgetWise PDF Report',
      );
    } else {
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/budget_report_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File(path);
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles(
        [XFile(path)],
        subject: 'BudgetWise PDF Report',
      );
    }
  }
}
