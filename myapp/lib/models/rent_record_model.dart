import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:myapp/models/rent_status.dart';

@immutable
class RentRecordModel {
  final String id;
  final String tenantId;
  final String propertyId;
  final String unitId;
  final String ownerId;
  final double amount;
  final double paidAmount;
  final String month;
  /// Rent period key ('yyyy-MM', or 'yyyy-MM-dd' for weekly/fortnightly); null on legacy records.
  final String? period;
  final RentStatus status;
  final DateTime dueDate;
  final DateTime? paymentDate;
  final String? paymentMethod;
  final String? notes;
  final String title;

  const RentRecordModel({
    required this.id,
    required this.tenantId,
    required this.propertyId,
    required this.unitId,
    required this.ownerId,
    required this.amount,
    this.paidAmount = 0.0,
    required this.month,
    this.period,
    required this.status,
    required this.dueDate,
    this.paymentDate,
    this.paymentMethod,
    this.notes,
    this.title = 'Monthly Rent',
  });

  /// Remaining balance still owed on this record.
  double get outstanding {
    final remaining = amount - paidAmount;
    return remaining < 0 ? 0 : remaining;
  }

  String get periodKey => period ?? month;

  /// Accepts both 'paid' and the legacy 'RentStatus.paid' spelling.
  static RentStatus parseStatus(Object? raw) {
    final value = raw?.toString().split('.').last;
    return RentStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RentStatus.pending,
    );
  }

  factory RentRecordModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RentRecordModel(
      id: doc.id,
      tenantId: data['tenantId'] ?? '',
      propertyId: data['propertyId'] ?? '',
      unitId: data['unitId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      paidAmount: (data['paidAmount'] ?? 0).toDouble(),
      month: data['month'] ?? '',
      period: data['period'] as String?,
      status: parseStatus(data['status']),
      dueDate: (data['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentDate: (data['paymentDate'] as Timestamp?)?.toDate(),
      paymentMethod: data['paymentMethod'],
      notes: data['notes'],
      title: data['title'] ?? 'Monthly Rent',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'tenantId': tenantId,
      'propertyId': propertyId,
      'unitId': unitId,
      'ownerId': ownerId,
      'amount': amount,
      'paidAmount': paidAmount,
      'month': month,
      if (period != null) 'period': period,
      'status': status.toString().split('.').last,
      'dueDate': Timestamp.fromDate(dueDate),
      'paymentDate': paymentDate != null ? Timestamp.fromDate(paymentDate!) : null,
      'paymentMethod': paymentMethod,
      'notes': notes,
      'title': title,
    };
  }

  RentRecordModel copyWith({
    String? id,
    String? tenantId,
    String? propertyId,
    String? unitId,
    String? ownerId,
    double? amount,
    double? paidAmount,
    String? month,
    String? period,
    RentStatus? status,
    DateTime? dueDate,
    DateTime? paymentDate,
    String? paymentMethod,
    String? notes,
    String? title,
  }) {
    return RentRecordModel(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      propertyId: propertyId ?? this.propertyId,
      unitId: unitId ?? this.unitId,
      ownerId: ownerId ?? this.ownerId,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      month: month ?? this.month,
      period: period ?? this.period,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      paymentDate: paymentDate ?? this.paymentDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      title: title ?? this.title,
    );
  }
}
