import 'package:flutter/material.dart';
import 'package:myapp/l10n/l10n_ext.dart';
import 'package:myapp/utils/rent_schedule.dart';

class RentTerms {
  final RentFrequency frequency;
  final int dueDay;
  final int leaseTermMonths;
  final double increasePercent;
  final int increaseIntervalMonths;

  const RentTerms({
    required this.frequency,
    required this.dueDay,
    required this.leaseTermMonths,
    required this.increasePercent,
    required this.increaseIntervalMonths,
  });

  RentTerms copyWith({
    RentFrequency? frequency,
    int? dueDay,
    int? leaseTermMonths,
    double? increasePercent,
    int? increaseIntervalMonths,
  }) =>
      RentTerms(
        frequency: frequency ?? this.frequency,
        dueDay: dueDay ?? this.dueDay,
        leaseTermMonths: leaseTermMonths ?? this.leaseTermMonths,
        increasePercent: increasePercent ?? this.increasePercent,
        increaseIntervalMonths: increaseIntervalMonths ?? this.increaseIntervalMonths,
      );
}

/// Form fields for a unit's rent terms: frequency, due day, lease length and
/// the rent-increase rule.
class RentTermsEditor extends StatefulWidget {
  final RentTerms initial;
  final ValueChanged<RentTerms> onChanged;

  const RentTermsEditor({super.key, required this.initial, required this.onChanged});

  @override
  State<RentTermsEditor> createState() => _RentTermsEditorState();
}

class _RentTermsEditorState extends State<RentTermsEditor> {
  late RentTerms _terms = widget.initial;
  late final _leaseController =
      TextEditingController(text: widget.initial.leaseTermMonths.toString());
  late final _percentController = TextEditingController(
      text: _trimZero(widget.initial.increasePercent));
  late final _intervalController =
      TextEditingController(text: widget.initial.increaseIntervalMonths.toString());

  static String _trimZero(double v) =>
      v % 1 == 0 ? v.toStringAsFixed(0) : v.toString();

  @override
  void dispose() {
    _leaseController.dispose();
    _percentController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  void _update(RentTerms t) {
    setState(() => _terms = t);
    widget.onChanged(t);
  }

  String _ordinal(int day) {
    if (day % 100 >= 11 && day % 100 <= 13) return '${day}th';
    return switch (day % 10) { 1 => '${day}st', 2 => '${day}nd', 3 => '${day}rd', _ => '${day}th' };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<RentFrequency>(
          initialValue: _terms.frequency,
          decoration: InputDecoration(
            labelText: context.l10n?.rentFrequency ?? 'Rent Frequency',
            prefixIcon: const Icon(Icons.repeat_rounded),
            border: const OutlineInputBorder(),
          ),
          items: RentFrequency.values
              .map((f) => DropdownMenuItem(value: f, child: Text(rentFrequencyLabel(context, f))))
              .toList(),
          onChanged: (f) {
            if (f != null) _update(_terms.copyWith(frequency: f));
          },
        ),
        const SizedBox(height: 16),
        if (_terms.frequency.isDayBased)
          Text(
            'Rent falls due every ${_terms.frequency == RentFrequency.weekly ? 'week' : 'two weeks'}, counted from the tenant\'s rent start date.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          )
        else
          DropdownButtonFormField<int>(
            initialValue: _terms.dueDay.clamp(1, 31),
            decoration: const InputDecoration(
              labelText: 'Rent Due Day of Month',
              prefixIcon: Icon(Icons.calendar_today_outlined),
              border: OutlineInputBorder(),
            ),
            items: List.generate(31, (i) => i + 1)
                .map((d) => DropdownMenuItem(value: d, child: Text(_ordinal(d))))
                .toList(),
            onChanged: (d) {
              if (d != null) _update(_terms.copyWith(dueDay: d));
            },
          ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _leaseController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: context.l10n?.leaseTermMonths ?? 'Lease Term (months)',
            helperText: 'e.g. 11 or 12. Use 0 for no fixed term.',
            prefixIcon: const Icon(Icons.event_repeat_rounded),
            border: const OutlineInputBorder(),
          ),
          validator: (v) {
            final n = int.tryParse(v ?? '');
            return (n == null || n < 0 || n > 120) ? 'Enter 0–120' : null;
          },
          onChanged: (v) {
            final n = int.tryParse(v);
            if (n != null) _update(_terms.copyWith(leaseTermMonths: n));
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _percentController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: context.l10n?.rentIncreasePercent ?? 'Rent Increase %',
                  helperText: '0 to turn off',
                  prefixIcon: const Icon(Icons.trending_up_rounded),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  return (n == null || n < 0 || n > 100) ? 'Enter 0–100' : null;
                },
                onChanged: (v) {
                  final n = double.tryParse(v);
                  if (n != null) _update(_terms.copyWith(increasePercent: n));
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _intervalController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Every (months)',
                  helperText: 'e.g. 12',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return (n == null || n < 1 || n > 120) ? 'Enter 1–120' : null;
                },
                onChanged: (v) {
                  final n = int.tryParse(v);
                  if (n != null) _update(_terms.copyWith(increaseIntervalMonths: n));
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
