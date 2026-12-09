import 'package:myapp/models/property_model.dart';
import 'package:myapp/models/rent_record_model.dart';
import 'package:myapp/models/rent_status.dart';
import 'package:myapp/models/transaction_model.dart';
import 'package:myapp/models/tx_category.dart';

class PropertyPnl {
  final String propertyId;
  final String name;
  final double income;
  final double expense;

  const PropertyPnl(this.propertyId, this.name, this.income, this.expense);

  double get net => income - expense;
}

class MonthBucket {
  final DateTime month;
  final double income;
  final double expense;

  const MonthBucket(this.month, this.income, this.expense);
}

class PnlReport {
  final DateTime from;
  final DateTime to;
  final double income;
  final double expense;
  final Map<String, double> incomeByCategory;
  final Map<String, double> expenseByCategory;
  final List<PropertyPnl> properties;
  final List<MonthBucket> months;
  final double depositsReceived;
  final double depositsRefunded;
  final double outstandingDues;
  final List<TransactionModel> transactions;

  const PnlReport({
    required this.from,
    required this.to,
    required this.income,
    required this.expense,
    required this.incomeByCategory,
    required this.expenseByCategory,
    required this.properties,
    required this.months,
    required this.depositsReceived,
    required this.depositsRefunded,
    required this.outstandingDues,
    required this.transactions,
  });

  double get net => income - expense;
}

class StatementLine {
  final DateTime date;
  final String description;
  final double charge;
  final double payment;
  final double balance;

  const StatementLine(this.date, this.description, this.charge, this.payment, this.balance);
}

class TenantStatement {
  final double openingBalance;
  final List<StatementLine> lines;

  const TenantStatement(this.openingBalance, this.lines);

  double get closingBalance => lines.isEmpty ? openingBalance : lines.last.balance;
  double get totalCharges => lines.fold(0, (s, l) => s + l.charge);
  double get totalPayments => lines.fold(0, (s, l) => s + l.payment);
}

/// Pure report calculations (no Firestore), so they can be unit-tested.
class ReportService {
  ReportService._();

  static bool _inRange(DateTime d, DateTime from, DateTime to) =>
      !d.isBefore(from) && d.isBefore(to);

  /// Profit & loss for [from] (inclusive) to [to] (exclusive). Security
  /// deposits are reported separately and excluded from income/expense.
  static PnlReport profitAndLoss({
    required List<TransactionModel> transactions,
    required List<PropertyModel> properties,
    required List<RentRecordModel> rentRecords,
    required DateTime from,
    required DateTime to,
    String? propertyId,
  }) {
    final txs = transactions
        .where((t) => _inRange(t.date, from, to))
        .where((t) => propertyId == null || t.propertyId == propertyId)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    var income = 0.0, expense = 0.0, depIn = 0.0, depOut = 0.0;
    final incomeByCat = <String, double>{};
    final expenseByCat = <String, double>{};
    final perProperty = <String, List<double>>{};
    final perMonth = <DateTime, List<double>>{};

    for (var m = DateTime(from.year, from.month, 1);
        m.isBefore(to);
        m = DateTime(m.year, m.month + 1, 1)) {
      perMonth[m] = [0, 0];
    }

    for (final t in txs) {
      final cat = t.effectiveCategory;
      if (cat == TxCategory.depositReceived) {
        depIn += t.amount;
        continue;
      }
      if (cat == TxCategory.depositRefund) {
        depOut += t.amount;
        continue;
      }
      final isIncome = t.type == TransactionType.income;
      final bucket = perProperty.putIfAbsent(t.propertyId, () => [0, 0]);
      final month = perMonth[DateTime(t.date.year, t.date.month, 1)];
      if (isIncome) {
        income += t.amount;
        incomeByCat[cat] = (incomeByCat[cat] ?? 0) + t.amount;
        bucket[0] += t.amount;
        if (month != null) month[0] += t.amount;
      } else {
        expense += t.amount;
        expenseByCat[cat] = (expenseByCat[cat] ?? 0) + t.amount;
        bucket[1] += t.amount;
        if (month != null) month[1] += t.amount;
      }
    }

    final names = {for (final p in properties) p.id: p.name};
    final propertyRows = perProperty.entries
        .map((e) => PropertyPnl(e.key, names[e.key] ?? 'Other', e.value[0], e.value[1]))
        .toList()
      ..sort((a, b) => b.net.compareTo(a.net));

    final outstanding = rentRecords
        .where((r) => r.status != RentStatus.paid)
        .where((r) => propertyId == null || r.propertyId == propertyId)
        .where((r) => r.dueDate.isBefore(to))
        .fold<double>(0, (s, r) => s + r.outstanding);

    return PnlReport(
      from: from,
      to: to,
      income: income,
      expense: expense,
      incomeByCategory: incomeByCat,
      expenseByCategory: expenseByCat,
      properties: propertyRows,
      months: perMonth.entries.map((e) => MonthBucket(e.key, e.value[0], e.value[1])).toList(),
      depositsReceived: depIn,
      depositsRefunded: depOut,
      outstandingDues: outstanding,
      transactions: txs,
    );
  }

  /// Charges (rent records) and payments for one tenant, with a running
  /// balance. Activity before [from] rolls into the opening balance.
  static TenantStatement tenantStatement({
    required String tenantId,
    required List<RentRecordModel> rentRecords,
    required List<TransactionModel> transactions,
    required DateTime from,
    required DateTime to,
  }) {
    final events = <({DateTime date, String desc, double charge, double payment})>[];
    for (final r in rentRecords.where((r) => r.tenantId == tenantId)) {
      events.add((date: r.dueDate, desc: '${r.title} (${r.periodKey})', charge: r.amount, payment: 0));
    }
    for (final t in transactions.where((t) =>
        t.tenantId == tenantId &&
        t.type == TransactionType.income &&
        !TxCategory.isDeposit(t.effectiveCategory))) {
      events.add((date: t.date, desc: t.description, charge: 0, payment: t.amount));
    }
    // Charges before payments on the same day keep the running balance intuitive.
    events.sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c != 0 ? c : b.charge.compareTo(a.charge);
    });

    var opening = 0.0;
    var balance = 0.0;
    final lines = <StatementLine>[];
    for (final e in events) {
      if (e.date.isBefore(from)) {
        opening += e.charge - e.payment;
        balance = opening;
        continue;
      }
      if (!e.date.isBefore(to)) continue;
      balance += e.charge - e.payment;
      lines.add(StatementLine(e.date, e.desc, e.charge, e.payment, balance));
    }
    return TenantStatement(opening, lines);
  }

  static String _csvCell(Object? v) {
    final s = v?.toString() ?? '';
    final needsQuotes = s.contains(',') || s.contains('"') || s.contains('\n');
    // Leading =,+,-,@ would be evaluated as a formula by spreadsheet apps.
    final safe = RegExp(r'^[=+\-@]').hasMatch(s) && double.tryParse(s) == null ? "'$s" : s;
    return needsQuotes ? '"${safe.replaceAll('"', '""')}"' : safe;
  }

  static String toCsv(List<List<Object?>> rows) =>
      rows.map((r) => r.map(_csvCell).join(',')).join('\r\n');
}
