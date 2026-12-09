import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:myapp/models/property_model.dart';
import 'package:myapp/models/rent_record_model.dart';
import 'package:myapp/models/tenant_model.dart';
import 'package:myapp/models/transaction_model.dart';
import 'package:myapp/models/tx_category.dart';
import 'package:myapp/models/user_model.dart';
import 'package:myapp/services/database_service.dart';
import 'package:myapp/services/report_pdf.dart';
import 'package:myapp/services/report_service.dart';
import 'package:myapp/utils/app_format.dart';
import 'package:myapp/utils/file_exporter.dart';
import 'package:myapp/l10n/l10n_ext.dart';

enum _Preset { thisMonth, lastMonth, thisYear, lastYear, last12Months, custom }

class _ReportData {
  final List<TransactionModel> transactions;
  final List<PropertyModel> properties;
  final List<RentRecordModel> records;
  final List<TenantModel> tenants;
  const _ReportData(this.transactions, this.properties, this.records, this.tenants);
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Stream<_ReportData>? _stream;
  _Preset _preset = _Preset.thisYear;
  DateTimeRange? _custom;
  String? _propertyId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = Provider.of<UserModel?>(context);
    if (_stream == null && user != null) {
      final db = Provider.of<DatabaseService>(context, listen: false);
      _stream = CombineLatestStream.combine4(
        db.allTransactions(user.uid).onErrorReturn(const []),
        db.getProperties(user.uid).onErrorReturn(const []),
        db.getAllRentRecords(user.uid).onErrorReturn(const []),
        db.getTenants(user.uid).onErrorReturn(const []),
        (List<TransactionModel> t, List<PropertyModel> p, List<RentRecordModel> r, List<TenantModel> te) =>
            _ReportData(t, p, r, te),
      ).shareReplay(maxSize: 1);
    }
  }

  (DateTime, DateTime) get _range {
    final now = DateTime.now();
    return switch (_preset) {
      _Preset.thisMonth => (DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 1)),
      _Preset.lastMonth => (DateTime(now.year, now.month - 1, 1), DateTime(now.year, now.month, 1)),
      _Preset.thisYear => (DateTime(now.year, 1, 1), DateTime(now.year + 1, 1, 1)),
      _Preset.lastYear => (DateTime(now.year - 1, 1, 1), DateTime(now.year, 1, 1)),
      _Preset.last12Months => (DateTime(now.year, now.month - 11, 1), DateTime(now.year, now.month + 1, 1)),
      _Preset.custom => _custom == null
          ? (DateTime(now.year, 1, 1), DateTime(now.year + 1, 1, 1))
          : (_custom!.start, DateTime(_custom!.end.year, _custom!.end.month, _custom!.end.day + 1)),
    };
  }

  String _presetLabel(_Preset p) {
    final l = context.l10n;
    return switch (p) {
      _Preset.thisMonth => l?.thisMonth ?? 'This month',
      _Preset.lastMonth => l?.lastMonth ?? 'Last month',
      _Preset.thisYear => l?.thisYear ?? 'This year',
      _Preset.lastYear => l?.lastYear ?? 'Last year',
      _Preset.last12Months => l?.last12Months ?? 'Last 12 months',
      _Preset.custom => _custom == null
          ? (l?.customRange ?? 'Custom…')
          : '${AppFormat.shortDate(_custom!.start)} – ${AppFormat.shortDate(_custom!.end)}',
    };
  }

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _custom ?? DateTimeRange(start: DateTime(now.year, 1, 1), end: now),
    );
    if (picked != null) {
      setState(() {
        _custom = picked;
        _preset = _Preset.custom;
      });
    }
  }

  Future<void> _exportCsv(PnlReport r, String currency) async {
    final rows = <List<Object?>>[
      ['Date', 'Type', 'Category', 'Description', 'Property', 'Amount', 'Currency'],
      ...r.transactions.map((t) => [
            t.date.toIso8601String().substring(0, 10),
            t.type == TransactionType.income ? 'Income' : 'Expense',
            TxCategory.label(t.effectiveCategory),
            t.description,
            r.properties.where((p) => p.propertyId == t.propertyId).firstOrNull?.name ?? '',
            AppFormat.csvAmount(t.amount),
            currency,
          ]),
    ];
    final (from, _) = _range;
    await _guard(() => FileExporter.saveCsv(ReportService.toCsv(rows),
        'niyan_transactions_${from.toIso8601String().substring(0, 10)}.csv'));
  }

  Future<void> _exportPdf(PnlReport r, UserModel user, List<PropertyModel> properties) async {
    final propertyName = _propertyId == null ? null : properties.where((p) => p.id == _propertyId).firstOrNull?.name;
    await _guard(() async {
      final bytes = await ReportPdf.profitAndLoss(r,
          currency: user.currency, owner: user.name ?? user.email ?? '', propertyName: propertyName);
      return FileExporter.sharePdf(bytes, 'niyan_profit_loss.pdf');
    });
  }

  Future<void> _guard(Future<bool> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserModel?>(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n?.reports ?? 'Reports')),
      body: user == null || _stream == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<_ReportData>(
              stream: _stream,
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final data = snap.data!;
                final (from, to) = _range;
                final report = ReportService.profitAndLoss(
                  transactions: data.transactions,
                  properties: data.properties,
                  rentRecords: data.records,
                  from: from,
                  to: to,
                  propertyId: _propertyId,
                );
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                  children: [
                    _filters(data.properties),
                    const SizedBox(height: 16),
                    _summary(report, user.currency),
                    const SizedBox(height: 16),
                    _chart(report),
                    const SizedBox(height: 16),
                    _breakdown(context.l10n?.incomeByCategory ?? 'Income by category', report.incomeByCategory, Colors.green, user.currency),
                    _breakdown(context.l10n?.expensesByCategory ?? 'Expenses by category', report.expenseByCategory, Colors.redAccent, user.currency),
                    if (_propertyId == null && report.properties.length > 1) _propertyTable(report, user.currency),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.table_chart_outlined),
                            label: Text(context.l10n?.exportCsv ?? 'Export CSV'),
                            onPressed: () => _exportCsv(report, user.currency),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: Text(context.l10n?.profitLossPdf ?? 'P&L PDF'),
                            onPressed: () => _exportPdf(report, user, data.properties),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _tenantStatements(data, user),
                  ],
                );
              },
            ),
    );
  }

  Widget _filters(List<PropertyModel> properties) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ..._Preset.values.map((p) => ChoiceChip(
              label: Text(_presetLabel(p)),
              selected: _preset == p,
              onSelected: (_) => p == _Preset.custom ? _pickCustom() : setState(() => _preset = p),
            )),
        if (properties.length > 1)
          DropdownButton<String?>(
            value: _propertyId,
            hint: Text(context.l10n?.allProperties ?? 'All properties'),
            items: [
              DropdownMenuItem<String?>(value: null, child: Text(context.l10n?.allProperties ?? 'All properties')),
              ...properties.map((p) => DropdownMenuItem<String?>(value: p.id, child: Text(p.name))),
            ],
            onChanged: (v) => setState(() => _propertyId = v),
          ),
      ],
    );
  }

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        child: child,
      );

  Widget _kpi(String label, String value, Color color) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            ),
          ],
        ),
      );

  Widget _summary(PnlReport r, String currency) {
    String m(double v) => AppFormat.money(v, currency: currency);
    final l = context.l10n;
    return _card(
      child: Column(
        children: [
          Row(children: [
            _kpi(l?.income ?? 'Income', m(r.income), Colors.green.shade700),
            _kpi(l?.expenses ?? 'Expenses', m(r.expense), Colors.redAccent),
            _kpi(l?.netProfit ?? 'Net profit', m(r.net), r.net >= 0 ? Colors.teal : Colors.redAccent),
          ]),
          const Divider(height: 24),
          Row(children: [
            _kpi(l?.outstandingDues ?? 'Outstanding dues', m(r.outstandingDues), Colors.orange.shade800),
            _kpi(l?.depositsIn ?? 'Deposits in', m(r.depositsReceived), Colors.blueGrey),
            _kpi(l?.depositsOut ?? 'Deposits out', m(r.depositsRefunded), Colors.blueGrey),
          ]),
        ],
      ),
    );
  }

  Widget _chart(PnlReport r) {
    if (r.months.isEmpty) return const SizedBox.shrink();
    final maxY = r.months.fold<double>(0, (s, b) => [s, b.income, b.expense].reduce((a, c) => a > c ? a : c));
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n?.incomeVsExpenses ?? 'Income vs expenses', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: maxY <= 0 ? 1 : maxY * 1.15,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                      AppFormat.money(rod.toY),
                      const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= r.months.length) return const SizedBox.shrink();
                        // Thin labels out on long ranges so they don't overlap.
                        final step = (r.months.length / 6).ceil();
                        if (i % step != 0) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(AppFormat.monthYear(r.months[i].month), style: const TextStyle(fontSize: 10)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < r.months.length; i++)
                    BarChartGroupData(x: i, barsSpace: 2, barRods: [
                      BarChartRodData(toY: r.months[i].income, color: Colors.green, width: 6),
                      BarChartRodData(toY: r.months[i].expense, color: Colors.redAccent, width: 6),
                    ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakdown(String title, Map<String, double> values, Color color, String currency) {
    if (values.isEmpty) return const SizedBox.shrink();
    final total = values.values.fold<double>(0, (s, v) => s + v);
    final entries = values.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...entries.map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: Text(TxCategory.label(e.key))),
                        Text(AppFormat.money(e.value, currency: currency), style: const TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: total > 0 ? e.value / total : 0,
                        color: color,
                        backgroundColor: color.withValues(alpha: 0.1),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _propertyTable(PnlReport r, String currency) {
    String m(double v) => AppFormat.money(v, currency: currency);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n?.byProperty ?? 'By property', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
            ...r.properties.map((p) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(p.name),
                  subtitle: Text('In ${m(p.income)} · Out ${m(p.expense)}'),
                  trailing: Text(m(p.net),
                      style: TextStyle(fontWeight: FontWeight.bold, color: p.net >= 0 ? Colors.teal : Colors.redAccent)),
                )),
          ],
        ),
      ),
    );
  }

  Widget _tenantStatements(_ReportData data, UserModel user) {
    final tenants = data.tenants
        .where((t) => _propertyId == null || t.propertyId == _propertyId)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (tenants.isEmpty) return const SizedBox.shrink();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n?.tenantStatements ?? 'Tenant statements', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          Text('Charges, payments and running balance for the selected period.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ...tenants.map((t) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(t.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  final (from, to) = _range;
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => _TenantStatementView(
                      tenant: t,
                      statement: ReportService.tenantStatement(
                        tenantId: t.id,
                        rentRecords: data.records,
                        transactions: data.transactions,
                        from: from,
                        to: to,
                      ),
                      from: from,
                      to: to,
                      user: user,
                    ),
                  ));
                },
              )),
        ],
      ),
    );
  }
}

class _TenantStatementView extends StatelessWidget {
  final TenantModel tenant;
  final TenantStatement statement;
  final DateTime from;
  final DateTime to;
  final UserModel user;

  const _TenantStatementView({
    required this.tenant,
    required this.statement,
    required this.from,
    required this.to,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    String m(double v) => AppFormat.money(v, currency: user.currency);
    final lastDay = to.subtract(const Duration(days: 1));
    return Scaffold(
      appBar: AppBar(
        title: Text(tenant.name),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            icon: const Icon(Icons.table_chart_outlined),
            onPressed: () => _run(context, () => FileExporter.saveCsv(
                  ReportService.toCsv([
                    ['Date', 'Description', 'Charge', 'Payment', 'Balance', 'Currency'],
                    ['', 'Opening balance', '', '', AppFormat.csvAmount(statement.openingBalance), user.currency],
                    ...statement.lines.map((l) => [
                          l.date.toIso8601String().substring(0, 10),
                          l.description,
                          l.charge > 0 ? AppFormat.csvAmount(l.charge) : '',
                          l.payment > 0 ? AppFormat.csvAmount(l.payment) : '',
                          AppFormat.csvAmount(l.balance),
                          user.currency,
                        ]),
                  ]),
                  'statement_${tenant.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}.csv',
                )),
          ),
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => _run(context, () async {
              final bytes = await ReportPdf.tenantStatement(statement,
                  tenantName: tenant.name, from: from, to: to, currency: user.currency, owner: user.name ?? user.email ?? '');
              return FileExporter.sharePdf(bytes, 'statement_${tenant.id}.pdf');
            }),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${AppFormat.date(from)} – ${AppFormat.date(lastDay)}', style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Opening balance'),
            trailing: Text(m(statement.openingBalance), style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          const Divider(),
          if (statement.lines.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No activity in this period.'))),
          ...statement.lines.map((l) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.description),
                subtitle: Text(AppFormat.date(l.date)),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(l.charge > 0 ? '+${m(l.charge)}' : '-${m(l.payment)}',
                        style: TextStyle(color: l.charge > 0 ? Colors.redAccent : Colors.green, fontWeight: FontWeight.w600)),
                    Text('Bal ${m(l.balance)}', style: const TextStyle(fontSize: 11)),
                  ],
                ),
              )),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Closing balance', style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: Text(m(statement.closingBalance),
                style: TextStyle(fontWeight: FontWeight.bold, color: statement.closingBalance > 0 ? Colors.redAccent : Colors.green)),
          ),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, Future<bool> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }
}
