import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/services/report_pdf.dart';
import 'package:myapp/services/report_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('P&L and statement PDFs render with the bundled fonts', () async {
    final report = ReportService.profitAndLoss(
      transactions: const [],
      properties: const [],
      rentRecords: const [],
      from: DateTime(2026, 1, 1),
      to: DateTime(2026, 4, 1),
    );
    final pnl = await ReportPdf.profitAndLoss(report, currency: 'INR', owner: 'Test Owner');
    expect(String.fromCharCodes(pnl.take(4)), '%PDF');

    final statement = await ReportPdf.tenantStatement(
      const TenantStatement(0, []),
      tenantName: 'Ravi',
      from: DateTime(2026, 1, 1),
      to: DateTime(2026, 2, 1),
      currency: 'JPY',
      owner: 'Test Owner',
    );
    expect(String.fromCharCodes(statement.take(4)), '%PDF');
  });
}
