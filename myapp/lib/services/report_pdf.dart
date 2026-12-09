import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:myapp/models/tx_category.dart';
import 'package:myapp/services/report_service.dart';
import 'package:myapp/utils/app_format.dart';

/// Builds PDF versions of reports. Amounts use currency codes because the
/// bundled font has no glyph for some symbols (e.g. ₹).
class ReportPdf {
  ReportPdf._();

  static Future<pw.ThemeData> _theme() async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/google_fonts/OpenSans-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/google_fonts/Roboto-Medium.ttf'));
    return pw.ThemeData.withFont(base: regular, bold: bold);
  }

  static String _m(double v, String currency) => AppFormat.moneyCode(v, currency: currency);

  static pw.Widget _header(String title, String subtitle) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text(subtitle, style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
          pw.Divider(),
        ],
      );

  static pw.Widget _table(List<String> headers, List<List<String>> rows) => pw.TableHelper.fromTextArray(
        headers: headers,
        data: rows,
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        cellStyle: const pw.TextStyle(fontSize: 10),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
        cellAlignments: {for (var i = 1; i < headers.length; i++) i: pw.Alignment.centerRight},
      );

  static Future<Uint8List> profitAndLoss(PnlReport r,
      {required String currency, required String owner, String? propertyName}) async {
    final doc = pw.Document(theme: await _theme());
    final period = '${AppFormat.date(r.from)} – ${AppFormat.date(r.to.subtract(const Duration(days: 1)))}';
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (_) => [
        _header('Profit & Loss Statement', '$owner · ${propertyName ?? 'All properties'} · $period'),
        _table(['Summary', 'Amount'], [
          ['Income', _m(r.income, currency)],
          ['Expenses', _m(r.expense, currency)],
          ['Net profit', _m(r.net, currency)],
          ['Outstanding dues', _m(r.outstandingDues, currency)],
          ['Deposits received (not income)', _m(r.depositsReceived, currency)],
          ['Deposits refunded (not expense)', _m(r.depositsRefunded, currency)],
        ]),
        pw.SizedBox(height: 16),
        if (r.incomeByCategory.isNotEmpty)
          _table(['Income by category', 'Amount'],
              r.incomeByCategory.entries.map((e) => [TxCategory.label(e.key), _m(e.value, currency)]).toList()),
        pw.SizedBox(height: 16),
        if (r.expenseByCategory.isNotEmpty)
          _table(['Expenses by category', 'Amount'],
              r.expenseByCategory.entries.map((e) => [TxCategory.label(e.key), _m(e.value, currency)]).toList()),
        pw.SizedBox(height: 16),
        if (r.properties.isNotEmpty)
          _table(['Property', 'Income', 'Expenses', 'Net'],
              r.properties.map((p) => [p.name, _m(p.income, currency), _m(p.expense, currency), _m(p.net, currency)]).toList()),
        pw.SizedBox(height: 16),
        _table(['Month', 'Income', 'Expenses', 'Net'],
            r.months.map((m) => [AppFormat.monthYear(m.month), _m(m.income, currency), _m(m.expense, currency), _m(m.income - m.expense, currency)]).toList()),
      ],
    ));
    return doc.save();
  }

  static Future<Uint8List> tenantStatement(TenantStatement s,
      {required String tenantName, required DateTime from, required DateTime to, required String currency, required String owner}) async {
    final doc = pw.Document(theme: await _theme());
    final period = '${AppFormat.date(from)} – ${AppFormat.date(to.subtract(const Duration(days: 1)))}';
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (_) => [
        _header('Tenant Statement: $tenantName', '$owner · $period'),
        pw.Text('Opening balance: ${_m(s.openingBalance, currency)}'),
        pw.SizedBox(height: 8),
        _table(['Date', 'Description', 'Charge', 'Payment', 'Balance'],
            s.lines.map((l) => [
                  AppFormat.date(l.date),
                  l.description,
                  l.charge > 0 ? _m(l.charge, currency) : '',
                  l.payment > 0 ? _m(l.payment, currency) : '',
                  _m(l.balance, currency),
                ]).toList()),
        pw.SizedBox(height: 8),
        pw.Text('Closing balance: ${_m(s.closingBalance, currency)}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      ],
    ));
    return doc.save();
  }
}
