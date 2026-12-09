import 'package:flutter/foundation.dart';
import 'package:myapp/models/rent_record_model.dart';
import 'package:myapp/models/tenant_model.dart';

@immutable
class ActionItem {
  final TenantModel tenant;
  final String title;
  final String subtitle;
  final double amount;
  final bool isOverdue;
  final DateTime dueDate;
  final String month;
  final String propertyName;
  final String unitNumber;
  final String? rentRecordId;
  final List<String> rentRecordIds;
  final String propertyId;
  final String unitId;
  final List<RentRecordModel> records;

  const ActionItem({
    required this.tenant,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isOverdue,
    required this.dueDate,
    required this.month,
    this.propertyName = '',
    this.unitNumber = '',
    this.rentRecordId,
    this.rentRecordIds = const [],
    this.propertyId = '',
    this.unitId = '',
    this.records = const [],
  });
}
