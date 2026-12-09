import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';
import 'package:myapp/models/maintenance_model.dart';
import 'package:myapp/models/transaction_model.dart';
import 'package:myapp/models/tx_category.dart';
import 'package:myapp/services/notification_service.dart';
import 'package:myapp/utils/app_format.dart';

class MaintenanceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Tasks for the given properties. Queried per propertyId so co-owners pass
  /// the security rules.
  Stream<List<MaintenanceModel>> forProperties(List<String> propertyIds) {
    if (propertyIds.isEmpty) return Stream.value(const []);
    final streams = propertyIds.map((pid) => _db
        .collection('maintenance')
        .where('propertyId', isEqualTo: pid)
        .snapshots()
        .map((s) => s.docs.map(MaintenanceModel.fromFirestore).toList())
        .onErrorReturn(const []));
    return CombineLatestStream.list(streams).map((lists) {
      final all = lists.expand((l) => l).toList()
        ..sort((a, b) {
          // Open work first, then by urgency, then newest.
          final s = a.status.index.compareTo(b.status.index);
          if (s != 0) return s;
          final p = b.priority.index.compareTo(a.priority.index);
          if (p != 0) return p;
          return b.reportedDate.compareTo(a.reportedDate);
        });
      return all;
    });
  }

  Future<void> save(MaintenanceModel m) async {
    final ref = m.id.isEmpty
        ? _db.collection('maintenance').doc()
        : _db.collection('maintenance').doc(m.id);
    await ref.set(m.toFirestore());
    await _syncReminder(ref.id, m);
  }

  /// Marks a task done; a positive [cost] is booked as an expense once.
  Future<void> complete(MaintenanceModel m, {double? cost, DateTime? completedOn}) async {
    final when = completedOn ?? DateTime.now();
    final batch = _db.batch();
    String? txId = m.expenseTransactionId;
    if (cost != null && cost > 0 && txId == null) {
      final txRef = _db.collection('transactions').doc();
      txId = txRef.id;
      batch.set(
          txRef,
          TransactionModel(
            id: txRef.id,
            unitId: m.unitId ?? '',
            propertyId: m.propertyId,
            ownerId: m.ownerId,
            description: 'Maintenance: ${m.title}',
            amount: cost,
            date: when,
            type: TransactionType.expense,
            category: m.category == 'Cleaning' ? TxCategory.cleaning : TxCategory.repairs,
          ).toFirestore());
    }
    batch.update(_db.collection('maintenance').doc(m.id), {
      'status': MaintenanceStatus.done.name,
      'completedDate': Timestamp.fromDate(when),
      if (cost != null) 'cost': cost,
      'expenseTransactionId': txId,
    });
    await batch.commit();
    await NotificationService().cancelMaintenanceReminder(m.id);
  }

  Future<void> delete(String id) async {
    await _db.collection('maintenance').doc(id).delete();
    await NotificationService().cancelMaintenanceReminder(id);
  }

  Future<void> _syncReminder(String id, MaintenanceModel m) async {
    if (m.status == MaintenanceStatus.done || m.reminderAt == null) {
      await NotificationService().cancelMaintenanceReminder(id);
      return;
    }
    await NotificationService().scheduleMaintenanceReminder(
      maintenanceId: id,
      title: 'Maintenance: ${m.title}',
      body: '${m.priority.label} priority · ${m.category} · ${AppFormat.date(m.reminderAt!)}',
      when: m.reminderAt!,
    );
  }
}
