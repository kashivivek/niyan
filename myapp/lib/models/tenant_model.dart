import 'package:cloud_firestore/cloud_firestore.dart';

enum TenantStatus { active, past }

class TenantModel {
  final String id;
  final String name;
  final String? phoneNumber;
  final String? alternatePhone; // #6 - second mobile
  final String? email;
  final double rentAmount; // kept for legacy, not required in forms
  final DateTime dueDate;
  final DateTime moveInDate;
  final TenantStatus status;
  final String ownerId;
  final String propertyId;
  final String assignedUnitId;
  final bool isAssignedToUnit;
  final String? photoUrl;
  final double securityDeposit; // #7: Captured once per tenant
  final double depositReceived;
  final double depositApplied; // put toward unpaid dues (e.g. at move-out)
  final double depositRefunded;
  final String? societyId;
  final DateTime? rentTrackingStartDate;
  final DateTime? lastRentIncreaseDate;

  TenantModel({
    required this.id,
    required this.name,
    this.phoneNumber,
    this.alternatePhone,
    this.email,
    this.rentAmount = 0.0,
    required this.dueDate,
    required this.moveInDate,
    this.status = TenantStatus.active,
    required this.ownerId,
    required this.propertyId,
    required this.assignedUnitId,
    this.isAssignedToUnit = false,
    this.photoUrl,
    this.securityDeposit = 0.0,
    this.depositReceived = 0.0,
    this.depositApplied = 0.0,
    this.depositRefunded = 0.0,
    this.societyId,
    this.rentTrackingStartDate,
    this.lastRentIncreaseDate,
  });

  /// Deposit currently held for the tenant.
  double get depositHeld {
    final held = depositReceived - depositApplied - depositRefunded;
    return held < 0 ? 0 : held;
  }

  /// Deposit that can still be applied or refunded. Falls back to the agreed
  /// amount when no receipt was ever recorded (older tenants).
  double get depositAvailable {
    if (depositReceived > 0) return depositHeld;
    final left = securityDeposit - depositApplied - depositRefunded;
    return left < 0 ? 0 : left;
  }

  factory TenantModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return TenantModel(
      id: doc.id,
      name: data['name'] ?? '',
      phoneNumber: data['phoneNumber'] as String?,
      alternatePhone: data['alternatePhone'] as String?,
      email: data['email'] as String?,
      rentAmount: (data['rentAmount'] ?? 0).toDouble(),
      dueDate: (data['dueDate'] as Timestamp).toDate(),
      moveInDate: (data['moveInDate'] as Timestamp).toDate(),
      status: TenantStatus.values.firstWhere(
        (e) => e.toString() == data['status'],
        orElse: () => TenantStatus.active,
      ),
      ownerId: data['ownerId'] ?? '',
      propertyId: data['propertyId'] ?? '',
      assignedUnitId: data['assignedUnitId'] ?? '',
      isAssignedToUnit: data['isAssignedToUnit'] ?? false,
      photoUrl: data['photoUrl'] as String?,
      securityDeposit: (data['securityDeposit'] ?? 0).toDouble(),
      depositReceived: (data['depositReceived'] ?? 0).toDouble(),
      depositApplied: (data['depositApplied'] ?? 0).toDouble(),
      depositRefunded: (data['depositRefunded'] ?? 0).toDouble(),
      societyId: data['societyId'] as String?,
      rentTrackingStartDate: data['rentTrackingStartDate'] != null ? (data['rentTrackingStartDate'] as Timestamp).toDate() : null,
      lastRentIncreaseDate: data['lastRentIncreaseDate'] != null ? (data['lastRentIncreaseDate'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'phoneNumber': phoneNumber,
      'alternatePhone': alternatePhone,
      'email': email,
      'rentAmount': rentAmount,
      'dueDate': Timestamp.fromDate(dueDate),
      'moveInDate': Timestamp.fromDate(moveInDate),
      'status': status.toString(),
      'ownerId': ownerId,
      'propertyId': propertyId,
      'assignedUnitId': assignedUnitId,
      'isAssignedToUnit': isAssignedToUnit,
      'photoUrl': photoUrl,
      'securityDeposit': securityDeposit,
      'depositReceived': depositReceived,
      'depositApplied': depositApplied,
      'depositRefunded': depositRefunded,
      'societyId': societyId,
      'rentTrackingStartDate': rentTrackingStartDate != null ? Timestamp.fromDate(rentTrackingStartDate!) : null,
      'lastRentIncreaseDate': lastRentIncreaseDate != null ? Timestamp.fromDate(lastRentIncreaseDate!) : null,
    };
  }

  TenantModel copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? alternatePhone,
    String? email,
    double? rentAmount,
    DateTime? dueDate,
    DateTime? moveInDate,
    TenantStatus? status,
    String? ownerId,
    String? propertyId,
    String? assignedUnitId,
    bool? isAssignedToUnit,
    String? photoUrl,
    double? securityDeposit,
    DateTime? rentTrackingStartDate,
    DateTime? lastRentIncreaseDate,
  }) {
    return TenantModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      alternatePhone: alternatePhone ?? this.alternatePhone,
      email: email ?? this.email,
      rentAmount: rentAmount ?? this.rentAmount,
      dueDate: dueDate ?? this.dueDate,
      moveInDate: moveInDate ?? this.moveInDate,
      status: status ?? this.status,
      ownerId: ownerId ?? this.ownerId,
      propertyId: propertyId ?? this.propertyId,
      assignedUnitId: assignedUnitId ?? this.assignedUnitId,
      isAssignedToUnit: isAssignedToUnit ?? this.isAssignedToUnit,
      photoUrl: photoUrl ?? this.photoUrl,
      securityDeposit: securityDeposit ?? this.securityDeposit,
      depositReceived: depositReceived,
      depositApplied: depositApplied,
      depositRefunded: depositRefunded,
      societyId: this.societyId,
      rentTrackingStartDate: rentTrackingStartDate ?? this.rentTrackingStartDate,
      lastRentIncreaseDate: lastRentIncreaseDate ?? this.lastRentIncreaseDate,
    );
  }
}
