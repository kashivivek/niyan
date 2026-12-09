import 'package:flutter/material.dart';
import 'package:myapp/models/move_out_summary.dart';
import 'package:myapp/models/tenant_model.dart';
import 'package:myapp/services/database_service.dart';
import 'package:myapp/utils/currency_helper.dart';

/// Confirms a move-out, optionally applying the security deposit to unpaid
/// dues, then shows the resulting settlement.
Future<void> confirmMoveOut({
  required BuildContext context,
  required DatabaseService databaseService,
  required TenantModel tenant,
  required String unitLabel,
  required String unitId,
  required String propertyId,
  String? currency,
}) async {
  final tenantName = tenant.name;
  final securityDeposit = tenant.depositAvailable;
  var applyDeposit = securityDeposit > 0;
  // The calling widget is usually rebuilt away once the unit becomes vacant,
  // so show the settlement from the navigator's (stable) context.
  final navContext = Navigator.of(context).context;
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Confirm Move Out'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mark $tenantName as moved out from $unitLabel?'),
            if (securityDeposit > 0) ...[
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: applyDeposit,
                onChanged: (v) => setState(() => applyDeposit = v ?? false),
                title: Text(
                  'Apply security deposit (${CurrencyHelper.format(securityDeposit, currency)}) to unpaid dues',
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Move Out', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    ),
  );

  if (confirmed != true) return;

  MoveOutSummary summary;
  try {
    summary = await databaseService.unassignTenantFromUnit(
      unitId: unitId,
      tenantId: tenant.id,
      propertyId: propertyId,
      ownerId: tenant.ownerId,
      applyDeposit: applyDeposit,
    );
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Move out failed: $e')));
    return;
  }
  if (!navContext.mounted) return;

  String fmt(double v) => CurrencyHelper.format(v, currency);
  await showDialog<void>(
    context: navContext,
    builder: (ctx) => AlertDialog(
      title: const Text('Move-out Settlement'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Unpaid dues: ${fmt(summary.totalDue)}'),
          Text('Deposit applied: ${fmt(summary.depositApplied)}'),
          const SizedBox(height: 8),
          if (summary.remainingDue > 0)
            Text('Still owed by tenant: ${fmt(summary.remainingDue)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
          if (summary.depositRefundDue > 0)
            Text('Deposit to refund: ${fmt(summary.depositRefundDue)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
          if (summary.remainingDue <= 0 && summary.depositRefundDue <= 0)
            const Text('All settled.', style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      actions: [
        if (summary.depositRefundDue > 0)
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await databaseService.recordDepositRefund(
                    tenant: tenant, amount: summary.depositRefundDue);
                messenger.showSnackBar(
                    SnackBar(content: Text('Refund of ${fmt(summary.depositRefundDue)} recorded.')));
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text('Could not record refund: $e')));
              }
            },
            child: const Text('Record Refund Paid'),
          ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
      ],
    ),
  );
}
