import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/property_model.dart';
import 'package:myapp/models/rent_record_model.dart';
import 'package:myapp/models/rent_status.dart';
import 'package:myapp/models/transaction_model.dart';
import 'package:myapp/models/tx_category.dart';
import 'package:myapp/services/report_service.dart';

TransactionModel tx(String id, DateTime d, double amt, TransactionType type,
        {String prop = 'p1', String? cat, String? tenant, String desc = 'x'}) =>
    TransactionModel(
      id: id,
      unitId: 'u1',
      propertyId: prop,
      ownerId: 'o1',
      description: desc,
      amount: amt,
      date: d,
      type: type,
      category: cat,
      tenantId: tenant,
    );

RentRecordModel rec(String id, DateTime due, double amt, {RentStatus s = RentStatus.pending, double paid = 0}) =>
    RentRecordModel(
      id: id,
      tenantId: 't1',
      propertyId: 'p1',
      unitId: 'u1',
      ownerId: 'o1',
      amount: amt,
      paidAmount: paid,
      month: '${due.year}-${due.month.toString().padLeft(2, '0')}',
      status: s,
      dueDate: due,
    );

void main() {
  final props = [
    PropertyModel(id: 'p1', name: 'Alpha', address: '', city: '', type: PropertyType.flat, ownerId: 'o1'),
    PropertyModel(id: 'p2', name: 'Beta', address: '', city: '', type: PropertyType.flat, ownerId: 'o1'),
  ];

  test('P&L sums income and expense by category and property, excluding deposits', () {
    final r = ReportService.profitAndLoss(
      transactions: [
        tx('a', DateTime(2026, 1, 5), 1000, TransactionType.income, cat: TxCategory.rent),
        tx('b', DateTime(2026, 2, 5), 1000, TransactionType.income, cat: TxCategory.rent, prop: 'p2'),
        tx('c', DateTime(2026, 2, 9), 300, TransactionType.expense, cat: TxCategory.repairs),
        tx('d', DateTime(2026, 1, 1), 5000, TransactionType.income, cat: TxCategory.depositReceived),
        tx('e', DateTime(2026, 2, 1), 2000, TransactionType.expense, cat: TxCategory.depositRefund),
        tx('out', DateTime(2026, 3, 1), 999, TransactionType.income, cat: TxCategory.rent),
      ],
      properties: props,
      rentRecords: [rec('r1', DateTime(2026, 2, 1), 1000, paid: 400, s: RentStatus.partial)],
      from: DateTime(2026, 1, 1),
      to: DateTime(2026, 3, 1),
    );

    expect(r.income, 2000);
    expect(r.expense, 300);
    expect(r.net, 1700);
    expect(r.incomeByCategory, {TxCategory.rent: 2000});
    expect(r.expenseByCategory, {TxCategory.repairs: 300});
    expect(r.depositsReceived, 5000);
    expect(r.depositsRefunded, 2000);
    expect(r.outstandingDues, 600);
    expect(r.months.length, 2);
    expect(r.months[1].income, 1000);
    expect(r.months[1].expense, 300);
    expect(r.properties.firstWhere((p) => p.propertyId == 'p1').net, 700);
  });

  test('property filter limits transactions and dues', () {
    final r = ReportService.profitAndLoss(
      transactions: [
        tx('a', DateTime(2026, 1, 5), 1000, TransactionType.income, cat: TxCategory.rent),
        tx('b', DateTime(2026, 1, 6), 700, TransactionType.income, cat: TxCategory.rent, prop: 'p2'),
      ],
      properties: props,
      rentRecords: const [],
      from: DateTime(2026, 1, 1),
      to: DateTime(2026, 2, 1),
      propertyId: 'p2',
    );
    expect(r.income, 700);
    expect(r.properties.single.name, 'Beta');
  });

  test('tenant statement carries an opening balance and running balance', () {
    final s = ReportService.tenantStatement(
      tenantId: 't1',
      rentRecords: [
        rec('dec', DateTime(2025, 12, 5), 1000),
        rec('jan', DateTime(2026, 1, 5), 1000),
      ],
      transactions: [
        tx('p0', DateTime(2025, 12, 10), 600, TransactionType.income, tenant: 't1', cat: TxCategory.rent),
        tx('p1', DateTime(2026, 1, 5), 1400, TransactionType.income, tenant: 't1', cat: TxCategory.rent),
        tx('dep', DateTime(2026, 1, 2), 9000, TransactionType.income, tenant: 't1', cat: TxCategory.depositReceived),
      ],
      from: DateTime(2026, 1, 1),
      to: DateTime(2026, 2, 1),
    );
    expect(s.openingBalance, 400);
    expect(s.lines.map((l) => l.balance), [1400, 0]);
    expect(s.closingBalance, 0);
  });

  test('CSV escapes commas, quotes and formula injection', () {
    final csv = ReportService.toCsv([
      ['a,b', 'say "hi"', '=SUM(A1)', -5, 'plain'],
    ]);
    expect(csv, '"a,b","say ""hi""",\'=SUM(A1),-5,plain');
  });
}
