import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:myapp/utils/rent_schedule.dart';

class UnitModel {
  final String id;
  final String propertyId;
  final String ownerId;
  final String unitNumber;
  /// Rent amount per [rentFrequency] period (field name kept for existing data).
  final double monthlyRent;
  final int rentDueDate; // Day of the month (monthly/quarterly/yearly)
  final RentFrequency rentFrequency;
  final int leaseTermMonths; // 0 = no fixed term
  final double rentIncreasePercent; // 0 = no automatic increase reminder
  final int rentIncreaseIntervalMonths;
  final String status; // e.g., 'occupied', 'vacant'
  final int sqft;
  final int bedrooms;
  final int bathrooms;
  final String? currentTenantId;
  final String? currentTenancyHistoryId;
  final List<String> previousTenantIds;
  final double balanceDue;
  final String? societyId;
  final DateTime? rentPaymentDate;
  final DateTime? lastVacatedDate;

  UnitModel({
    required this.id,
    required this.propertyId,
    required this.ownerId,
    required this.unitNumber,
    required this.monthlyRent,
    required this.rentDueDate,
    this.rentFrequency = RentFrequency.monthly,
    this.leaseTermMonths = 12,
    this.rentIncreasePercent = 5,
    this.rentIncreaseIntervalMonths = 12,
    required this.sqft,
    required this.bedrooms,
    required this.bathrooms,
    this.status = 'vacant',
    this.currentTenantId,
    this.currentTenancyHistoryId,
    this.previousTenantIds = const [],
    this.balanceDue = 0.0,
    this.societyId,
    this.rentPaymentDate,
    this.lastVacatedDate,
  });

  bool get isOccupied => currentTenantId != null && currentTenantId!.isNotEmpty;
  String? get tenantId => currentTenantId;

  factory UnitModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UnitModel(
      id: doc.id,
      propertyId: data['propertyId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      unitNumber: data['unitNumber'] ?? '',
      monthlyRent: (data['monthlyRent'] as num?)?.toDouble() ?? 0.0,
      rentDueDate: (data['rentDueDate'] as num?)?.toInt() ?? 1,
      rentFrequency: RentFrequencyX.parse(data['rentFrequency']),
      leaseTermMonths: (data['leaseTermMonths'] as num?)?.toInt() ?? 12,
      rentIncreasePercent: (data['rentIncreasePercent'] as num?)?.toDouble() ?? 5,
      rentIncreaseIntervalMonths: (data['rentIncreaseIntervalMonths'] as num?)?.toInt() ?? 12,
      sqft: (data['sqft'] as num?)?.toInt() ?? 0,
      bedrooms: (data['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (data['bathrooms'] as num?)?.toInt() ?? 0,
      status: data['status'] ?? 'vacant',
      currentTenantId: data['currentTenantId'] as String?,
      currentTenancyHistoryId: data['currentTenancyHistoryId'] as String?,
      previousTenantIds: List<String>.from(data['previousTenantIds'] ?? []),
      balanceDue: (data['balanceDue'] ?? 0).toDouble(),
      societyId: data['societyId'] as String?,
      rentPaymentDate: data['rentPaymentDate'] != null ? (data['rentPaymentDate'] as Timestamp).toDate() : null,
      lastVacatedDate: data['lastVacatedDate'] != null ? (data['lastVacatedDate'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'propertyId': propertyId,
      'ownerId': ownerId,
      'unitNumber': unitNumber,
      'monthlyRent': monthlyRent,
      'rentDueDate': rentDueDate,
      'rentFrequency': rentFrequency.name,
      'leaseTermMonths': leaseTermMonths,
      'rentIncreasePercent': rentIncreasePercent,
      'rentIncreaseIntervalMonths': rentIncreaseIntervalMonths,
      'sqft': sqft,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'status': status,
      'currentTenantId': currentTenantId,
      'currentTenancyHistoryId': currentTenancyHistoryId,
      'previousTenantIds': previousTenantIds,
      'balanceDue': balanceDue,
      'societyId': societyId,
      'rentPaymentDate': rentPaymentDate != null ? Timestamp.fromDate(rentPaymentDate!) : null,
      'lastVacatedDate': lastVacatedDate != null ? Timestamp.fromDate(lastVacatedDate!) : null,
    };
  }

  UnitModel copyWith({
    String? id,
    String? propertyId,
    String? ownerId,
    String? unitNumber,
    double? monthlyRent,
    int? rentDueDate,
    RentFrequency? rentFrequency,
    int? leaseTermMonths,
    double? rentIncreasePercent,
    int? rentIncreaseIntervalMonths,
    String? status,
    int? sqft,
    int? bedrooms,
    int? bathrooms,
    String? currentTenantId,
    String? currentTenancyHistoryId,
    List<String>? previousTenantIds,
    double? balanceDue,
    String? societyId,
    DateTime? rentPaymentDate,
    DateTime? lastVacatedDate,
  }) {
    return UnitModel(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      ownerId: ownerId ?? this.ownerId,
      unitNumber: unitNumber ?? this.unitNumber,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      rentDueDate: rentDueDate ?? this.rentDueDate,
      rentFrequency: rentFrequency ?? this.rentFrequency,
      leaseTermMonths: leaseTermMonths ?? this.leaseTermMonths,
      rentIncreasePercent: rentIncreasePercent ?? this.rentIncreasePercent,
      rentIncreaseIntervalMonths: rentIncreaseIntervalMonths ?? this.rentIncreaseIntervalMonths,
      status: status ?? this.status,
      sqft: sqft ?? this.sqft,
      bedrooms: bedrooms ?? this.bedrooms,
      bathrooms: bathrooms ?? this.bathrooms,
      currentTenantId: currentTenantId ?? this.currentTenantId,
      currentTenancyHistoryId: currentTenancyHistoryId ?? this.currentTenancyHistoryId,
      previousTenantIds: previousTenantIds ?? this.previousTenantIds,
      balanceDue: balanceDue ?? this.balanceDue,
      societyId: societyId ?? this.societyId,
      rentPaymentDate: rentPaymentDate ?? this.rentPaymentDate,
      lastVacatedDate: lastVacatedDate ?? this.lastVacatedDate,
    );
  }
}
