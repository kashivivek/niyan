import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:myapp/models/maintenance_model.dart';
import 'package:myapp/models/property_model.dart';
import 'package:myapp/models/unit_model.dart';
import 'package:myapp/models/user_model.dart';
import 'package:myapp/services/database_service.dart';
import 'package:myapp/services/maintenance_service.dart';
import 'package:myapp/utils/app_format.dart';
import 'package:myapp/l10n/l10n_ext.dart';

class _Lookup {
  final List<PropertyModel> properties;
  final List<UnitModel> units;
  final List<MaintenanceModel> tasks;
  const _Lookup(this.properties, this.units, this.tasks);
}

Color _priorityColor(MaintenancePriority p) => switch (p) {
      MaintenancePriority.low => Colors.blueGrey,
      MaintenancePriority.medium => Colors.blue,
      MaintenancePriority.high => Colors.orange.shade800,
      MaintenancePriority.urgent => Colors.redAccent,
    };

class MaintenanceScreen extends StatefulWidget {
  /// When set, the list is limited to one unit.
  final String? unitId;
  const MaintenanceScreen({super.key, this.unitId});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final _service = MaintenanceService();
  Stream<_Lookup>? _stream;
  MaintenanceStatus? _filter; // null = active (open + in progress)
  bool _showAll = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = Provider.of<UserModel?>(context);
    if (_stream == null && user != null) {
      final db = Provider.of<DatabaseService>(context, listen: false);
      _stream = db.getProperties(user.uid).switchMap((props) {
        return CombineLatestStream.combine2(
          db.allUnits(user.uid).onErrorReturn(const []),
          _service.forProperties(props.map((p) => p.id).toList()),
          (List<UnitModel> units, List<MaintenanceModel> tasks) => _Lookup(props, units, tasks),
        );
      }).shareReplay(maxSize: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n?.maintenanceLog ?? 'Maintenance Log')),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: Text(context.l10n?.logTask ?? 'Log Task'),
          onPressed: () async {
            final data = await _stream?.first;
            if (!context.mounted || data == null) return;
            _openForm(context, data, null);
          },
        ),
      ),
      body: _stream == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<_Lookup>(
              stream: _stream,
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final data = snap.data!;
                final tasks = data.tasks
                    .where((t) => widget.unitId == null || t.unitId == widget.unitId)
                    .where((t) => _showAll
                        ? true
                        : _filter == null
                            ? t.status != MaintenanceStatus.done
                            : t.status == _filter)
                    .toList();
                return Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        children: [
                          _chip('Active', !_showAll && _filter == null, () => setState(() { _showAll = false; _filter = null; })),
                          _chip('In Progress', !_showAll && _filter == MaintenanceStatus.inProgress,
                              () => setState(() { _showAll = false; _filter = MaintenanceStatus.inProgress; })),
                          _chip('Done', !_showAll && _filter == MaintenanceStatus.done,
                              () => setState(() { _showAll = false; _filter = MaintenanceStatus.done; })),
                          _chip('All', _showAll, () => setState(() => _showAll = true)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: tasks.isEmpty
                          ? Center(
                              child: Text('No maintenance tasks here yet.', style: TextStyle(color: Colors.grey.shade500)),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
                              itemCount: tasks.length,
                              itemBuilder: (context, i) => _tile(context, data, tasks[i]),
                            ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );

  String _location(_Lookup data, MaintenanceModel t) {
    final prop = data.properties.where((p) => p.id == t.propertyId).firstOrNull?.name ?? 'Property';
    final unit = t.unitId == null ? null : data.units.where((u) => u.id == t.unitId).firstOrNull?.unitNumber;
    return unit == null ? prop : '$prop · Unit $unit';
  }

  Widget _tile(BuildContext context, _Lookup data, MaintenanceModel t) {
    final color = _priorityColor(t.priority);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _openForm(context, data, t),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(t.status == MaintenanceStatus.done ? Icons.check_rounded : Icons.build_rounded, color: color),
        ),
        title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text([
          _location(data, t),
          '${t.category} · ${t.priority.label} · ${t.status.label}',
          if (t.status == MaintenanceStatus.done && t.completedDate != null)
            'Completed ${AppFormat.date(t.completedDate!)}${t.cost != null ? ' · ${AppFormat.money(t.cost!)}' : ''}'
          else if (t.reminderAt != null)
            'Reminder ${AppFormat.dateTime(t.reminderAt!)}',
        ].join('\n')),
        isThreeLine: true,
        trailing: t.isOverdueReminder ? Icon(Icons.alarm_rounded, color: Colors.orange.shade800) : null,
      ),
    );
  }

  void _openForm(BuildContext context, _Lookup data, MaintenanceModel? existing) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _MaintenanceForm(
        service: _service,
        properties: data.properties,
        units: data.units,
        existing: existing,
        presetUnitId: widget.unitId,
      ),
    ));
  }
}

class _MaintenanceForm extends StatefulWidget {
  final MaintenanceService service;
  final List<PropertyModel> properties;
  final List<UnitModel> units;
  final MaintenanceModel? existing;
  final String? presetUnitId;

  const _MaintenanceForm({
    required this.service,
    required this.properties,
    required this.units,
    this.existing,
    this.presetUnitId,
  });

  @override
  State<_MaintenanceForm> createState() => _MaintenanceFormState();
}

class _MaintenanceFormState extends State<_MaintenanceForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _description = TextEditingController(text: widget.existing?.description);
  late final _reportedBy = TextEditingController(text: widget.existing?.reportedBy);
  late final _vendorName = TextEditingController(text: widget.existing?.vendorName);
  late final _vendorPhone = TextEditingController(text: widget.existing?.vendorPhone);
  late String? _propertyId = widget.existing?.propertyId ??
      widget.units.where((u) => u.id == widget.presetUnitId).firstOrNull?.propertyId ??
      (widget.properties.length == 1 ? widget.properties.first.id : null);
  late String? _unitId = widget.existing?.unitId ?? widget.presetUnitId;
  late String _category = widget.existing?.category ?? 'Other';
  late MaintenancePriority _priority = widget.existing?.priority ?? MaintenancePriority.medium;
  late MaintenanceStatus _status = widget.existing?.status ?? MaintenanceStatus.open;
  late DateTime? _reminderAt = widget.existing?.reminderAt;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_title, _description, _reportedBy, _vendorName, _vendorPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _reminderAt ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminderAt ?? DateTime(now.year, now.month, now.day, 9)),
    );
    if (time == null) return;
    setState(() => _reminderAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = Provider.of<UserModel?>(context, listen: false);
    final owner = widget.properties.where((p) => p.id == _propertyId).firstOrNull?.ownerId ?? user?.uid ?? '';
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await widget.service.save(MaintenanceModel(
        id: widget.existing?.id ?? '',
        ownerId: owner,
        propertyId: _propertyId!,
        unitId: _unitId,
        title: _title.text.trim(),
        description: _description.text.trim(),
        category: _category,
        priority: _priority,
        status: _status,
        reportedBy: _clean(_reportedBy),
        reportedDate: widget.existing?.reportedDate ?? DateTime.now(),
        reminderAt: _reminderAt,
        completedDate: widget.existing?.completedDate,
        cost: widget.existing?.cost,
        vendorName: _clean(_vendorName),
        vendorPhone: _clean(_vendorPhone),
        expenseTransactionId: widget.existing?.expenseTransactionId,
      ));
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not save: $e')));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _complete() async {
    final existing = widget.existing!;
    final costController = TextEditingController(text: existing.cost?.toStringAsFixed(2) ?? '');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark as Done'),
        content: TextField(
          controller: costController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Cost (${AppFormat.currencySymbol()}) — optional',
            helperText: existing.expenseTransactionId == null
                ? 'A cost is recorded as an expense in your reports.'
                : 'Expense already recorded for this task.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Done')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await widget.service.complete(existing, cost: double.tryParse(costController.text.trim()));
      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not update: $e')));
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete task?'),
        content: const Text('Any expense already recorded for it stays in your transactions.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    await widget.service.delete(widget.existing!.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final units = widget.units.where((u) => u.propertyId == _propertyId).toList();
    final isDone = widget.existing?.status == MaintenanceStatus.done;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Log Maintenance' : 'Maintenance Task'),
        actions: [
          if (widget.existing != null)
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'What needs doing?', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _propertyId,
              decoration: const InputDecoration(labelText: 'Property', border: OutlineInputBorder()),
              items: widget.properties.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
              validator: (v) => v == null ? 'Choose a property' : null,
              onChanged: (v) => setState(() {
                _propertyId = v;
                _unitId = null;
              }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              key: ValueKey(_propertyId),
              initialValue: units.any((u) => u.id == _unitId) ? _unitId : null,
              decoration: const InputDecoration(labelText: 'Unit (optional)', border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Whole property')),
                ...units.map((u) => DropdownMenuItem<String?>(value: u.id, child: Text('Unit ${u.unitNumber}'))),
              ],
              onChanged: (v) => setState(() => _unitId = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                    items: maintenanceCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setState(() => _category = v ?? 'Other'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<MaintenancePriority>(
                    initialValue: _priority,
                    decoration: const InputDecoration(labelText: 'Priority', border: OutlineInputBorder()),
                    items: MaintenancePriority.values
                        .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                        .toList(),
                    onChanged: (v) => setState(() => _priority = v ?? MaintenancePriority.medium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!isDone)
              DropdownButtonFormField<MaintenanceStatus>(
                initialValue: _status == MaintenanceStatus.done ? MaintenanceStatus.open : _status,
                decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
                items: [MaintenanceStatus.open, MaintenanceStatus.inProgress]
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (v) => setState(() => _status = v ?? MaintenanceStatus.open),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Details', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reportedBy,
              decoration: const InputDecoration(
                labelText: 'Reported by (optional)',
                hintText: 'e.g. tenant name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _vendorName,
                    decoration: const InputDecoration(labelText: 'Vendor / technician', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _vendorPhone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Vendor phone',
                      border: const OutlineInputBorder(),
                      suffixIcon: _vendorPhone.text.trim().isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.call_outlined),
                              onPressed: () => launchUrl(Uri(scheme: 'tel', path: _vendorPhone.text.trim())),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!isDone)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.alarm_rounded),
                title: const Text('Reminder'),
                subtitle: Text(_reminderAt == null ? 'None' : AppFormat.dateTime(_reminderAt!)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_reminderAt != null)
                      IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _reminderAt = null)),
                    TextButton(onPressed: _pickReminder, child: const Text('Set')),
                  ],
                ),
              ),
            if (isDone)
              Text(
                'Completed ${AppFormat.date(widget.existing!.completedDate ?? DateTime.now())}'
                '${widget.existing!.cost != null ? ' · cost ${AppFormat.money(widget.existing!.cost!)}' : ''}',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.green.shade700),
              ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
            if (widget.existing != null && !isDone) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Mark as Done'),
                onPressed: _complete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
