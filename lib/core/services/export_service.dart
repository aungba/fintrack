import 'dart:io';
import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:drift/drift.dart' show Value;
import '../../data/database/app_database.dart';
import '../../data/daos/transaction_dao.dart';

class ExportService {
  final AppDatabase database;

  ExportService({required this.database});

  // Cached Myanmar font for PDF
  static pw.Font? _myanmarFont;

  /// Load NotoSansMyanmar font from bundled assets.
  /// This font supports Myanmar Unicode glyphs.
  Future<pw.Font> _getMyanmarFont() async {
    if (_myanmarFont != null) return _myanmarFont!;
    final fontData = await rootBundle.load('assets/fonts/NotoSansMyanmar-Regular.ttf');
    _myanmarFont = pw.Font.ttf(fontData);
    return _myanmarFont!;
  }

  // ─── CSV EXPORT ──────────────────────────────────────────────
  Future<String> exportToCSV({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final transactions = await _getTransactions(startDate, endDate);

    final rows = <List<String>>[
      // Header
      [
        'Date',
        'Type',
        'Category',
        'Account',
        'Amount',
        'Currency',
        'Description',
      ],
      // Data
      ...transactions.map((t) => [
            DateFormat('yyyy-MM-dd HH:mm').format(t.transaction.date),
            t.transaction.type.toUpperCase(),
            t.category.name,
            t.account.name,
            t.transaction.amount.toStringAsFixed(2),
            t.currency.code,
            t.transaction.description ?? '',
          ]),
    ];

    final csvData = const ListToCsvConverter().convert(rows);
    final file = await _saveToFile('fintrack_export.csv', csvData);
    return file.path;
  }

  // ─── JSON EXPORT ─────────────────────────────────────────────
  Future<String> exportToJSON({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final transactions = await _getTransactions(startDate, endDate);
    final accounts = await database.accountDao.watchAccountsWithCurrency().first;
    final categories = await database.categoryDao.getAllCategories();
    final currencies = await database.currencyDao.getAllCurrencies();

    final exportData = {
      'exportDate': DateTime.now().toIso8601String(),
      'app': 'FinTrack',
      'version': '1.0.0',
      'currencies': currencies.map((c) => {
            'code': c.code,
            'name': c.name,
            'symbol': c.symbol,
            'exchangeRate': c.exchangeRate,
            'isBase': c.isBase,
          }).toList(),
      'accounts': accounts.map((a) => {
            'name': a.account.name,
            'type': a.account.type,
            'currency': a.currency.code,
            'initialBalance': a.account.initialBalance,
            'currentBalance': a.currentBalance,
          }).toList(),
      'categories': categories.map((c) => {
            'name': c.name,
            'type': c.type,
            'icon': c.icon,
          }).toList(),
      'transactions': transactions.map((t) => {
            'date': t.transaction.date.toIso8601String(),
            'type': t.transaction.type,
            'amount': t.transaction.amount,
            'account': t.account.name,
            'category': t.category.name,
            'currency': t.currency.code,
            'exchangeRate': t.transaction.exchangeRate,
            'description': t.transaction.description,
          }).toList(),
    };

    final jsonString =
        const JsonEncoder.withIndent('  ').convert(exportData);
    final file = await _saveToFile('fintrack_export.json', jsonString);
    return file.path;
  }

  // ─── PDF EXPORT (PAYSLIP STYLE) ──────────────────────────────
  Future<String> exportToPDF({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final transactions = await _getTransactions(startDate, endDate);
    final accounts = await database.accountDao.watchAccountsWithCurrency().first;
    final baseCurrency = await database.currencyDao.getBaseCurrency();

    // Load Myanmar font
    final myanmarFont = await _getMyanmarFont();

    final now = DateTime.now();
    final dateRange = startDate != null && endDate != null
        ? '${DateFormat.yMMMd().format(startDate)} — ${DateFormat.yMMMd().format(endDate)}'
        : 'All Time';

    // Calculate totals
    double totalIncome = 0;
    double totalExpense = 0;
    for (final t in transactions) {
      if (t.transaction.type == 'income') {
        totalIncome += t.transaction.amount;
      } else if (t.transaction.type == 'expense') {
        totalExpense += t.transaction.amount;
      }
    }
    final netBalance = totalIncome - totalExpense;

    // Group by category for summary
    final categoryTotals = <String, double>{};
    final categoryIcons = <String, String>{};
    for (final t in transactions.where((t) => t.transaction.type == 'expense')) {
      categoryTotals[t.category.name] =
          (categoryTotals[t.category.name] ?? 0) + t.transaction.amount;
      categoryIcons[t.category.name] = t.category.icon;
    }

    // Sort categories by amount descending
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Create theme with Myanmar font fallback
    final pdfTheme = pw.ThemeData.withFont(
      base: myanmarFont,
      bold: myanmarFont,
    );

    final pdf = pw.Document(theme: pdfTheme);
    final formatter =
        NumberFormat.currency(symbol: baseCurrency.symbol, decimalDigits: 2);

    // Colors
    const primaryColor = PdfColor.fromInt(0xFF6C63FF);
    const accentGreen = PdfColor.fromInt(0xFF00C48C);
    const accentRed = PdfColor.fromInt(0xFFFF6B6B);
    const grey = PdfColor.fromInt(0xFF6B6B80);
    const lightGrey = PdfColor.fromInt(0xFFF5F5FA);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        theme: pdfTheme,
        build: (context) => [
          // ── HEADER ──
          pw.Container(
            padding: const pw.EdgeInsets.all(24),
            decoration: const pw.BoxDecoration(
              color: primaryColor,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'FINTRACK',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Financial Statement',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      DateFormat.yMMMd().format(now),
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Period: $dateRange',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 24),

          // ── SUMMARY BOXES ──
          pw.Row(
            children: [
              _pdfSummaryBox('Total Income', formatter.format(totalIncome),
                  accentGreen, lightGrey),
              pw.SizedBox(width: 12),
              _pdfSummaryBox('Total Expense', formatter.format(totalExpense),
                  accentRed, lightGrey),
              pw.SizedBox(width: 12),
              _pdfSummaryBox(
                  'Net Balance',
                  formatter.format(netBalance),
                  netBalance >= 0 ? accentGreen : accentRed,
                  lightGrey),
            ],
          ),

          pw.SizedBox(height: 24),

          // ── ACCOUNTS ──
          _pdfSectionHeader('Account Balances'),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(3),
            },
            children: [
              // Header
              pw.TableRow(
                decoration:
                    const pw.BoxDecoration(color: PdfColor.fromInt(0xFFE8E8F0)),
                children: [
                  _pdfTableHeader('Account'),
                  _pdfTableHeader('Type'),
                  _pdfTableHeader('Currency'),
                  _pdfTableHeader('Balance'),
                ],
              ),
              // Data
              ...accounts.map((a) => pw.TableRow(
                    children: [
                      _pdfTableCell(a.account.name),
                      _pdfTableCell(_formatAccountType(a.account.type)),
                      _pdfTableCell('${a.currency.symbol} ${a.currency.code}'),
                      _pdfTableCell(
                        NumberFormat.currency(
                          symbol: a.currency.symbol,
                          decimalDigits: 2,
                        ).format(a.currentBalance),
                        align: pw.TextAlign.right,
                        bold: true,
                      ),
                    ],
                  )),
            ],
          ),

          pw.SizedBox(height: 24),

          // ── EXPENSE BY CATEGORY ──
          if (sortedCategories.isNotEmpty) ...[
            _pdfSectionHeader('Expense Breakdown by Category'),
            pw.SizedBox(height: 8),
            pw.Table(
              border:
                  pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(4),
                1: const pw.FlexColumnWidth(3),
                2: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFE8E8F0)),
                  children: [
                    _pdfTableHeader('Category'),
                    _pdfTableHeader('Amount'),
                    _pdfTableHeader('% of Total'),
                  ],
                ),
                ...sortedCategories.map((entry) {
                  final pct = totalExpense > 0
                      ? (entry.value / totalExpense * 100)
                      : 0.0;
                  return pw.TableRow(
                    children: [
                      _pdfTableCell(entry.key),
                      _pdfTableCell(
                        formatter.format(entry.value),
                        align: pw.TextAlign.right,
                      ),
                      _pdfTableCell(
                        '${pct.toStringAsFixed(1)}%',
                        align: pw.TextAlign.right,
                      ),
                    ],
                  );
                }),
                // Total row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF0F0F5)),
                  children: [
                    _pdfTableCell('TOTAL', bold: true),
                    _pdfTableCell(formatter.format(totalExpense),
                        align: pw.TextAlign.right, bold: true),
                    _pdfTableCell('100%',
                        align: pw.TextAlign.right, bold: true),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 24),
          ],

          // ── TRANSACTION DETAILS ──
          _pdfSectionHeader('Transaction Details'),
          pw.SizedBox(height: 8),
          pw.Table(
            border:
                pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(2.5),
              1: const pw.FlexColumnWidth(1.5),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
              4: const pw.FlexColumnWidth(2.5),
              5: const pw.FlexColumnWidth(3),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFE8E8F0)),
                children: [
                  _pdfTableHeader('Date'),
                  _pdfTableHeader('Type'),
                  _pdfTableHeader('Category'),
                  _pdfTableHeader('Account'),
                  _pdfTableHeader('Amount'),
                  _pdfTableHeader('Description'),
                ],
              ),
              ...transactions.map((t) {
                final isExpense = t.transaction.type == 'expense';
                return pw.TableRow(
                  children: [
                    _pdfTableCell(DateFormat('MM/dd/yy')
                        .format(t.transaction.date)),
                    _pdfTableCell(
                      t.transaction.type.toUpperCase(),
                      color: isExpense ? accentRed : accentGreen,
                    ),
                    _pdfTableCell(t.category.name),
                    _pdfTableCell(t.account.name),
                    _pdfTableCell(
                      '${isExpense ? "-" : "+"}${NumberFormat.currency(symbol: t.currency.symbol, decimalDigits: 2).format(t.transaction.amount)}',
                      align: pw.TextAlign.right,
                      color: isExpense ? accentRed : accentGreen,
                    ),
                    _pdfTableCell(
                        t.transaction.description ?? '—',
                        fontSize: 8),
                  ],
                );
              }),
            ],
          ),

          pw.SizedBox(height: 32),

          // ── FOOTER ──
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated by FinTrack',
                style: const pw.TextStyle(
                  color: grey,
                  fontSize: 9,
                ),
              ),
              pw.Text(
                DateFormat('yyyy-MM-dd HH:mm:ss').format(now),
                style: const pw.TextStyle(
                  color: grey,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    final dateStr = DateFormat('yyyyMMdd').format(now);
    final file =
        await _saveToFileBytes('fintrack_statement_$dateStr.pdf', bytes);
    return file.path;
  }

  // ─── PDF HELPER WIDGETS ───────────────────────────────────────

  static pw.Expanded _pdfSummaryBox(
      String label, String value, PdfColor accent, PdfColor bg) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          border: pw.Border(left: pw.BorderSide(color: accent, width: 4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: const pw.TextStyle(fontSize: 10, color: PdfColor.fromInt(0xFF6B6B80))),
            pw.SizedBox(height: 6),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _pdfSectionHeader(String title) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFF6C63FF),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Widget _pdfTableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
    );
  }

  static pw.Widget _pdfTableCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool bold = false,
    PdfColor? color,
    double fontSize = 9,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : null,
          color: color,
        ),
      ),
    );
  }

  String _formatAccountType(String type) {
    switch (type) {
      case 'cash':
        return 'Cash';
      case 'bank':
        return 'Bank';
      case 'savings':
        return 'Savings';
      case 'credit_card':
        return 'Credit Card';
      case 'e_wallet':
        return 'E-Wallet';
      default:
        return type;
    }
  }

  // ─── IMPORT ──────────────────────────────────────────────────

  Future<int> importFromCSV(String csvContent) async {
    final rows = const CsvToListConverter().convert(csvContent);
    if (rows.length <= 1) return 0; // Only header or empty

    int imported = 0;
    final categories = await database.categoryDao.getAllCategories();
    final accounts = await database.accountDao.getAllAccounts();
    final currencies = await database.currencyDao.getAllCurrencies();

    for (int i = 1; i < rows.length; i++) {
      try {
        final row = rows[i];
        final date = DateFormat('yyyy-MM-dd HH:mm').parse(row[0].toString());
        final type = row[1].toString().toLowerCase();
        final categoryName = row[2].toString();
        final accountName = row[3].toString();
        final amount = double.parse(row[4].toString());
        final currencyCode = row[5].toString();
        final description = row[6].toString();

        // Find matching category, account, currency
        final category = categories.firstWhere(
          (c) => c.name == categoryName,
          orElse: () => categories.first,
        );
        final account = accounts.firstWhere(
          (a) => a.name == accountName,
          orElse: () => accounts.first,
        );
        final currency = currencies.firstWhere(
          (c) => c.code == currencyCode,
          orElse: () => currencies.first,
        );

        await database.transactionDao.insertTransaction(
          TransactionsCompanion.insert(
            type: type,
            amount: amount,
            accountId: account.id,
            categoryId: category.id,
            currencyId: currency.id,
            date: date,
            description: Value(description.isEmpty ? null : description),
          ),
        );
        imported++;
      } catch (_) {
        // Skip invalid rows
        continue;
      }
    }
    return imported;
  }

  Future<int> importFromJSON(String jsonContent) async {
    try {
      final data = json.decode(jsonContent) as Map<String, dynamic>;
      final txnList = data['transactions'] as List? ?? [];

      final categories = await database.categoryDao.getAllCategories();
      final accounts = await database.accountDao.getAllAccounts();
      final currencies = await database.currencyDao.getAllCurrencies();

      int imported = 0;
      for (final txnMap in txnList) {
        try {
          final date = DateTime.parse(txnMap['date']);
          final type = txnMap['type'] as String;
          final amount = (txnMap['amount'] as num).toDouble();
          final categoryName = txnMap['category'] as String;
          final accountName = txnMap['account'] as String;
          final currencyCode = txnMap['currency'] as String;
          final description = txnMap['description'] as String?;

          final category = categories.firstWhere(
            (c) => c.name == categoryName,
            orElse: () => categories.first,
          );
          final account = accounts.firstWhere(
            (a) => a.name == accountName,
            orElse: () => accounts.first,
          );
          final currency = currencies.firstWhere(
            (c) => c.code == currencyCode,
            orElse: () => currencies.first,
          );

          await database.transactionDao.insertTransaction(
            TransactionsCompanion.insert(
              type: type,
              amount: amount,
              accountId: account.id,
              categoryId: category.id,
              currencyId: currency.id,
              date: date,
              description: Value(description),
            ),
          );
          imported++;
        } catch (_) {
          continue;
        }
      }
      return imported;
    } catch (_) {
      return 0;
    }
  }

  // ─── HELPERS ──────────────────────────────────────────────────

  Future<List<TransactionWithDetails>> _getTransactions(
      DateTime? startDate, DateTime? endDate) async {
    return await database.transactionDao
        .watchAllTransactions(startDate: startDate, endDate: endDate)
        .first;
  }

  Future<File> _saveToFile(String filename, String content) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsString(content);
    return file;
  }

  Future<File> _saveToFileBytes(String filename, List<int> bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes);
    return file;
  }

  /// Save file to the device's Downloads folder (Android) or Documents (iOS).
  /// Returns the saved file path.
  Future<String> saveToDownloads(String sourcePath) async {
    final sourceFile = File(sourcePath);
    final filename = sourcePath.split('/').last;

    Directory? targetDir;

    if (Platform.isAndroid) {
      // Save to external Downloads directory
      targetDir = Directory('/storage/emulated/0/Download');
      if (!await targetDir.exists()) {
        // Fallback: try getExternalStorageDirectory
        targetDir = await getExternalStorageDirectory();
      }
    } else if (Platform.isIOS) {
      // On iOS, getApplicationDocumentsDirectory already returns a
      // user-accessible location via Files app
      targetDir = await getApplicationDocumentsDirectory();
    }

    targetDir ??= await getApplicationDocumentsDirectory();

    final targetPath = '${targetDir.path}/$filename';
    final savedFile = await sourceFile.copy(targetPath);
    return savedFile.path;
  }

  Future<void> shareFile(String filePath) async {
    await Share.shareXFiles([XFile(filePath)]);
  }
}
