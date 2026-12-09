import 'package:cloud_firestore/cloud_firestore.dart';

enum MaintenanceStatus { open, inProgress, done }

enum MaintenancePriority { low, medium, high, urgent }

extension MaintenanceStatusX on MaintenanceStatus {
  String get label => switch (this) {
        MaintenanceStatus.open => 'Open',
        MaintenanceStatus.inProgress => 'In Progress',
        MaintenanceStatus.done => 'Done',
      };
}

extension MaintenancePriorityX on MaintenancePriority {
  String get label => switch (this) {
        MaintenancePriority.low => 'Low',
        MaintenancePriority.medium => 'Medium',
        MaintenancePriority.high => 'High',
        MaintenancePriority.urgent => 'Urgent',
      };
}

const maintenanceCategories = [
  'Plumbing', 'Electrical', 'Appliance', 'Painting', 'Carpentry',
  'Pest Control', 'Cleaning', 'Structural', 'Inspection', 'Other',
];

/// A maintenance or repair task, logged by the landlord (optionally on behalf
/// of a tenant).
class MaintenanceModel {
  final String id;
  final String ownerId;
  final String propertyId;
  final String? unitId;
  final String title;
  final String description;
  final String category;
  final MaintenancePriority priority;
  final MaintenanceStatus status;
  final String? reportedBy;
  final DateTime reportedDate;
  final DateTime? reminderAt;
  final DateTime? completedDate;
  final double? cost;
  final String? vendorName;
  final String? vendorPhone;
  final String? expenseTransactionId;

  const MaintenanceModel({
    required this.id,
    required this.ownerId,
    required this.propertyId,
    this.unitId,
    required this.title,
    this.description = '',
    this.category = 'Other',
    this.priority = MaintenancePriority.medium,
    this.status = MaintenanceStatus.open,
    this.reportedBy,
    required this.reportedDate,
    this.reminderAt,
    this.completedDate,
    this.cost,
    this.vendorName,
    this.vendorPhone,
    this.expenseTransactionId,
  });

  bool get isOverdueReminder =>
      status != MaintenanceStatus.done &&
      reminderAt != null &&
      reminderAt!.isBefore(DateTime.now());

  static DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

  factory MaintenanceModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return MaintenanceModel(
      id: doc.id,
      ownerId: d['ownerId'] ?? '',
      propertyId: d['propertyId'] ?? '',
      unitId: d['unitId'] as String?,
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      category: d['category'] ?? 'Other',
      priority: MaintenancePriority.values.firstWhere(
          (p) => p.name == d['priority'], orElse: () => MaintenancePriority.medium),
      status: MaintenanceStatus.values.firstWhere(
          (s) => s.name == d['status'], orElse: () => MaintenanceStatus.open),
      reportedBy: d['reportedBy'] as String?,
      reportedDate: _date(d['reportedDate']) ?? DateTime.now(),
      reminderAt: _date(d['reminderAt']),
      completedDate: _date(d['completedDate']),
      cost: (d['cost'] as num?)?.toDouble(),
      vendorName: d['vendorName'] as String?,
      vendorPhone: d['vendorPhone'] as String?,
      expenseTransactionId: d['expenseTransactionId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'ownerId': ownerId,
        'propertyId': propertyId,
        'unitId': unitId,
        'title': title,
        'description': description,
        'category': category,
        'priority': priority.name,
        'status': status.name,
        'reportedBy': reportedBy,
        'reportedDate': Timestamp.fromDate(reportedDate),
        'reminderAt': reminderAt != null ? Timestamp.fromDate(reminderAt!) : null,
        'completedDate': completedDate != null ? Timestamp.fromDate(completedDate!) : null,
        'cost': cost,
        'vendorName': vendorName,
        'vendorPhone': vendorPhone,
        'expenseTransactionId': expenseTransactionId,
      };
}
