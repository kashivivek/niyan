import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:myapp/models/property_model.dart';
import 'package:myapp/models/unit_model.dart';
import 'package:myapp/models/tenant_model.dart';
import 'package:myapp/models/transaction_model.dart';
import 'package:myapp/models/tenancy_history_model.dart';
import 'dart:developer' as developer;
import 'package:myapp/models/user_model.dart';
import 'package:myapp/models/detailed_tenancy_history_model.dart';
import 'package:myapp/models/rent_record_model.dart';
import 'package:intl/intl.dart';
import 'package:myapp/utils/app_format.dart';
import 'package:myapp/utils/rent_schedule.dart';
import 'package:rxdart/rxdart.dart';
import 'package:myapp/models/action_item_model.dart';
import 'package:myapp/models/notification_model.dart';
import 'package:myapp/models/rent_status.dart';
import 'package:myapp/models/move_out_summary.dart';
import 'package:myapp/models/tx_category.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String get currentOwnerId => FirebaseAuth.instance.currentUser?.uid ?? '';

  static const String feedbackDestination = 'kashivivek@gmail.com';

  Future<void> submitFeedback({
    required String userId,
    required String userEmail,
    required int rating,
    required String category,
    required String comment,
  }) async {
    final trimmedComment = comment.trim();
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating must be between 1 and 5.');
    }
    if (trimmedComment.length < 3 || trimmedComment.length > 2000) {
      throw ArgumentError('Feedback must be between 3 and 2000 characters.');
    }

    final feedbackRef = _db.collection('feedback').doc();
    final mailRef = _db.collection('mail').doc();
    final platform = kIsWeb ? 'web' : 'mobile';

    final feedback = {
      'userId': userId,
      'userEmail': userEmail,
      'rating': rating,
      'category': category,
      'comment': trimmedComment,
      'platform': platform,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'new',
    };

    final mail = {
      'to': feedbackDestination,
      'replyTo': userEmail,
      'message': {
        'subject': 'Niyan feedback ($rating/5) - $category',
        'text': [
          'New feedback from Niyan.',
          'From: $userEmail',
          'Platform: $platform',
          'Rating: $rating/5',
          'Category: $category',
          '',
          trimmedComment,
        ].join('\n'),
      },
      'createdAt': FieldValue.serverTimestamp(),
    };

    final batch = _db.batch();
    batch.set(feedbackRef, feedback);
    batch.set(mailRef, mail);
    await batch.commit();
  }

  static List<ActionItem> buildActionItems({
    required List<RentRecordModel> records,
    required List<TenantModel> tenants,
    required List<PropertyModel> properties,
    required List<UnitModel> units,
    String? ownerId,
  }) {
    final tenantMap = {for (var t in tenants) t.id: t};
    final propertyMap = {for (var p in properties) p.id: p};
    final unitMap = {for (var u in units) u.id: u};

    final today = DateTime.now();
    final limitDate = today.add(const Duration(days: 7));

    final grouped = <String, List<RentRecordModel>>{};

    for (final record in records) {
      if (record.status == RentStatus.paid) continue;
      if (record.dueDate.isAfter(limitDate)) continue;

      final unitTenantId = unitMap[record.unitId]?.currentTenantId;
      final resolvedTenantId = tenantMap.containsKey(record.tenantId)
          ? record.tenantId
          : (unitTenantId?.isNotEmpty == true ? unitTenantId! : record.tenantId);
      final key = '$resolvedTenantId|${record.propertyId}|${record.unitId}';
      grouped.putIfAbsent(key, () => <RentRecordModel>[]).add(record);
    }

    final items = grouped.entries.map((entry) {
      final recordGroup = entry.value
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

        final firstRecord = recordGroup.first;
        final unit = unitMap[firstRecord.unitId];
        final resolvedTenantId = tenantMap.containsKey(firstRecord.tenantId)
          ? firstRecord.tenantId
          : unit?.currentTenantId ?? firstRecord.tenantId;
        final tenant = tenantMap[resolvedTenantId] ??
          TenantModel(
          id: resolvedTenantId,
            name: 'Unknown',
            ownerId: ownerId ?? firstRecord.ownerId,
            propertyId: firstRecord.propertyId,
            moveInDate: DateTime.now(),
            dueDate: firstRecord.dueDate,
            assignedUnitId: firstRecord.unitId,
          );

          final resolvedPropertyId = propertyMap.containsKey(firstRecord.propertyId)
            ? firstRecord.propertyId
            : tenant.propertyId;
          final resolvedUnitId = unitMap.containsKey(firstRecord.unitId)
            ? firstRecord.unitId
            : tenant.assignedUnitId;
          final property = propertyMap[resolvedPropertyId];
          final resolvedUnit = unitMap[resolvedUnitId];
      final isOverdue = recordGroup.any((record) => today.isAfter(record.dueDate));
      // Use each record's own balance so what is shown is exactly what gets
      // recorded when marked paid (rent changes are synced into the records).
      final totalAmount = recordGroup.fold<double>(
          0, (sum, record) => sum + record.outstanding);

      // recordGroup is already sorted by due date, so labels come out in order.
      final months = <String>[];
      for (final record in recordGroup) {
        final label = AppFormat.monthYear(record.dueDate);
        if (!months.contains(label)) months.add(label);
      }

      return ActionItem(
        tenant: tenant,
        title: tenant.name,
        subtitle: [
          '${isOverdue ? 'Overdue' : 'Due'}: ${AppFormat.date(firstRecord.dueDate)}${recordGroup.length > 1 ? ' → ${AppFormat.date(recordGroup.last.dueDate)}' : ''}',
          if (property != null) property.name,
          'Unit ${resolvedUnit?.unitNumber ?? 'N/A'}',
        ].join(' · '),
        amount: totalAmount,
        isOverdue: isOverdue,
        dueDate: firstRecord.dueDate,
        month: months.join(', '),
        propertyName: property?.name ?? '',
        unitNumber: resolvedUnit?.unitNumber ?? '',
        rentRecordId: firstRecord.id,
        rentRecordIds: recordGroup.map((record) => record.id).toList(),
        propertyId: resolvedPropertyId,
        unitId: resolvedUnitId,
        records: List.unmodifiable(recordGroup),
      );
    }).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return items;
  }

  // Users
  Future<void> setUser(String uid, Map<String, dynamic> data) {
    return _db.collection('users').doc(uid).set(data);
  }

  Future<void> updateUser(UserModel user) {
    developer.log('Updating user profile for ${user.uid}: ${user.toMap()}');
    return _db
        .collection('users')
        .doc(user.uid)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromFirestore(doc);
    }
    return null;
  }

  // copyWith can't clear a field, so the UPI ID is written directly.
  Future<void> updateUpiId(String uid, String? upiId) {
    return _db.collection('users').doc(uid).update({'upiId': upiId});
  }

  // Properties
  Stream<List<PropertyModel>> getProperties(String ownerId) {
    final ownedStream = _db
        .collection('properties')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PropertyModel.fromFirestore(doc))
            .where((p) => p.societyId == null)
            .toList())
        .onErrorReturn(<PropertyModel>[]);

    final coOwnedStream = _db
        .collection('properties')
        .where('coOwnerIds', arrayContains: ownerId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PropertyModel.fromFirestore(doc))
            .where((p) => p.societyId == null)
            .toList())
        .onErrorReturn(<PropertyModel>[]);

    return CombineLatestStream.combine2(ownedStream, coOwnedStream,
        (List<PropertyModel> owned, List<PropertyModel> coOwned) {
      final allProps = [...owned, ...coOwned];
      final uniqueProps = <String, PropertyModel>{};
      for (var p in allProps) {
        uniqueProps[p.id] = p;
      }
      return uniqueProps.values.toList();
    });
  }

  Future<void> inviteCoOwner(String propertyId, String email) async {
    final query = await _db
        .collection('users')
        .where('email', isEqualTo: email.trim().toLowerCase())
        .limit(1)
        .get();
    if (query.docs.isEmpty) {
      throw Exception(
          'User with email $email not found. They must sign up first.');
    }

    final uid = query.docs.first.id;
    final property = await _db.collection('properties').doc(propertyId).get();
    if (!property.exists) throw Exception('Property not found.');

    final ownerId = property.data()?['ownerId'];
    if (ownerId == uid)
      throw Exception('This user is already the primary owner.');

    List<String> coOwnerIds =
        List<String>.from(property.data()?['coOwnerIds'] ?? []);
    if (coOwnerIds.contains(uid))
      throw Exception('This user is already a co-owner.');

    coOwnerIds.add(uid);
    await _db
        .collection('properties')
        .doc(propertyId)
        .update({'coOwnerIds': coOwnerIds});
  }

  Stream<List<PropertyModel>> getSocietyProperties(String societyId) {
    return _db
        .collection('properties')
        .where('societyId', isEqualTo: societyId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PropertyModel.fromFirestore(doc))
            .toList());
  }

  Stream<PropertyModel> getPropertyStream(String propertyId) {
    return _db
        .collection('properties')
        .doc(propertyId)
        .snapshots()
        .where((doc) => doc.exists && doc.data() != null)
        .map((doc) => PropertyModel.fromFirestore(doc));
  }

  Future<PropertyModel?> getPropertyFuture(String propertyId) async {
    final doc = await _db.collection('properties').doc(propertyId).get();
    if (!doc.exists) return null;
    return PropertyModel.fromFirestore(doc);
  }

  Future<UnitModel?> getUnitFuture(String unitId, String propertyId) async {
    final doc = await _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(unitId)
        .get();
    if (!doc.exists) return null;
    return UnitModel.fromFirestore(doc);
  }

  Future<void> addProperty(PropertyModel property) {
    return _db.collection('properties').add(property.toFirestore());
  }

  Future<void> updateProperty(PropertyModel property) {
    return _db
        .collection('properties')
        .doc(property.id)
        .update(property.toFirestore());
  }

  Future<void> deleteProperty(String propertyId) async {
    final unitsSnapshot = await _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .get();

    final batch = _db.batch();

    for (var doc in unitsSnapshot.docs) {
      final unitData = doc.data();
      if (unitData['currentTenantId'] != null) {
        final tenantRef =
            _db.collection('tenants').doc(unitData['currentTenantId']);
        batch.update(tenantRef, {'isAssignedToUnit': false});
      }
      batch.delete(doc.reference);
    }

    final propertyRef = _db.collection('properties').doc(propertyId);
    batch.delete(propertyRef);

    await batch.commit();
  }

  // Units
  Stream<List<UnitModel>> getUnits(String propertyId) {
    return _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => UnitModel.fromFirestore(doc)).toList());
  }

  Stream<List<Map<String, dynamic>>> allUnitsWithPropertyInfo(String ownerId) {
    return getProperties(ownerId).switchMap((properties) {
      if (properties.isEmpty) {
        return Stream.value(<Map<String, dynamic>>[]);
      }
      final unitStreams = properties.map((prop) {
        return getUnits(prop.id).map((units) {
          return units
              .map((u) => {
                    'unit': u,
                    'propertyName': prop.name,
                    'propertyId': prop.id,
                    'propertyAddress': prop.address,
                  })
              .toList();
        });
      }).toList();

      return CombineLatestStream.list(unitStreams).map((listOfLists) {
        return listOfLists.expand((x) => x).toList();
      });
    });
  }

  Stream<List<Map<String, dynamic>>> societyUnitsWithPropertyInfo(
      String societyId) {
    return getSocietyProperties(societyId).switchMap((properties) {
      if (properties.isEmpty) {
        return Stream.value(<Map<String, dynamic>>[]);
      }
      final unitStreams = properties.map((prop) {
        return getUnits(prop.id).map((units) {
          return units
              .map((u) => {
                    'unit': u,
                    'propertyName': prop.name,
                    'propertyId': prop.id,
                    'propertyAddress': prop.address,
                  })
              .toList();
        });
      }).toList();

      return CombineLatestStream.list(unitStreams).map((listOfLists) {
        return listOfLists.expand((x) => x).toList();
      });
    });
  }

  Stream<List<UnitModel>> allUnits(String ownerId) {
    return allUnitsWithPropertyInfo(ownerId)
        .map((list) => list.map((m) => m['unit'] as UnitModel).toList());
  }

  Stream<List<UnitModel>> getSocietyUnits(String societyId) {
    return societyUnitsWithPropertyInfo(societyId)
        .map((list) => list.map((m) => m['unit'] as UnitModel).toList());
  }

  Stream<UnitModel> getUnitStream(String unitId, String propertyId) {
    return _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(unitId)
        .snapshots()
        .where((snapshot) => snapshot.exists && snapshot.data() != null)
        .map((snapshot) => UnitModel.fromFirestore(snapshot));
  }

  Future<void> addUnit(UnitModel unit, String ownerId) {
    final newUnit = unit.copyWith(ownerId: ownerId);
    return _db
        .collection('properties')
        .doc(newUnit.propertyId)
        .collection('units')
        .add(newUnit.toFirestore());
  }

  Future<void> updateUnit(UnitModel unit) async {
    await _db
        .collection('properties')
        .doc(unit.propertyId)
        .collection('units')
        .doc(unit.id)
        .update(unit.toFirestore());
    await _syncPendingRentAmounts(
        propertyId: unit.propertyId, unitId: unit.id, newRent: unit.monthlyRent);
  }

  /// Applies a rent change to this unit's untouched Monthly Rent dues for the
  /// current and future months. Past months stay at the rate they were billed.
  Future<void> _syncPendingRentAmounts({
    required String propertyId,
    required String unitId,
    required double newRent,
  }) async {
    if (newRent <= 0) return;
    try {
      final now = DateTime.now();
      final currentMonthStart = DateTime(now.year, now.month, 1);
      final snap = await _db
          .collection('rentRecords')
          .where('propertyId', isEqualTo: propertyId)
          .where('unitId', isEqualTo: unitId)
          .get();
      final batch = _db.batch();
      var hasChanges = false;
      for (final doc in snap.docs) {
        final r = RentRecordModel.fromFirestore(doc);
        if (!RentSchedule.isRecurringRentTitle(r.title) ||
            r.status != RentStatus.pending ||
            r.paidAmount > 0 ||
            r.dueDate.isBefore(currentMonthStart) ||
            r.amount == newRent) {
          continue;
        }
        batch.update(doc.reference, {'amount': newRent});
        hasChanges = true;
      }
      if (hasChanges) await batch.commit();
    } catch (e) {
      developer.log('Rent sync after rent change failed: $e');
    }
  }

  Future<void> deleteUnit(String id, String propertyId) async {
    final unitRef = _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(id);

    final unitSnapshot = await unitRef.get();
    final unitData = unitSnapshot.data();

    final batch = _db.batch();

    if (unitData != null && unitData['currentTenantId'] != null) {
      final tenantId = unitData['currentTenantId'];
      final tenantRef = _db.collection('tenants').doc(tenantId);
      batch.update(tenantRef, {'isAssignedToUnit': false});
    }

    batch.delete(unitRef);
    await batch.commit();
  }

  // Tenants
  Stream<List<RentRecordModel>> getRentRecordsForTenant(String tenantId) {
    // A tenantId-only query can't satisfy the security rules (they need
    // ownerId or propertyId), so reuse the rules-valid per-property streams.
    return getAllRentRecords(currentOwnerId).map((records) {
      final list = records.where((r) => r.tenantId == tenantId).toList()
        ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
      return list;
    });
  }

  Stream<List<RentRecordModel>> getAllRentRecords(String ownerId) {
    return getProperties(ownerId).switchMap((properties) {
      if (properties.isEmpty) return Stream.value(<RentRecordModel>[]);
      final streams = properties.map((prop) => _db
          .collection('rentRecords')
          .where('propertyId', isEqualTo: prop.id)
          .snapshots()
          .map((snap) => snap.docs
              .map((doc) => RentRecordModel.fromFirestore(doc))
              .toList()));
      return CombineLatestStream.list(streams)
          .map((listOfLists) => listOfLists.expand((x) => x).toList());
    });
  }

  Future<void> updateRentRecord(RentRecordModel record) {
    return _db
        .collection('rentRecords')
        .doc(record.id)
        .update(record.toFirestore());
  }

  Stream<List<TenantModel>> getTenants(String ownerId) {
    return getProperties(ownerId).switchMap((properties) {
      final streams = <Stream<List<TenantModel>>>[];

      // Keep unassigned tenants owned by the user visible.
      streams.add(_db
          .collection('tenants')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => TenantModel.fromFirestore(doc))
              .toList())
            .onErrorReturn(<TenantModel>[]));

      // Co-owner access is resolved through the accessible property query.
      for (var prop in properties) {
        streams.add(_db
            .collection('tenants')
            .where('propertyId', isEqualTo: prop.id)
            .snapshots()
            .map((snapshot) => snapshot.docs
                .map((doc) => TenantModel.fromFirestore(doc))
              .toList())
            .onErrorReturn(<TenantModel>[]));
      }

      return CombineLatestStream.list(streams).map((listOfLists) {
        final allTenants = listOfLists.expand((x) => x).toList();
        final uniqueTenants = <String, TenantModel>{};
        for (var t in allTenants) {
          uniqueTenants[t.id] = t;
        }
        return uniqueTenants.values.toList();
      });
    });
  }

  Stream<List<TenantModel>> getAllTenants(String ownerId) {
    return getTenants(ownerId);
  }

  Stream<TenantModel?> getTenant(String tenantId) {
    return _db.collection('tenants').doc(tenantId).snapshots().map((snapshot) =>
        snapshot.exists ? TenantModel.fromFirestore(snapshot) : null);
  }

  Stream<List<TenantModel>> getAvailableTenants(String ownerId) {
    return getTenants(ownerId).map((tenants) {
      return tenants
          .where((t) => !t.isAssignedToUnit && t.status == TenantStatus.active)
          .toList();
    });
  }

  Future<DocumentReference> addTenant(TenantModel tenant) {
    return _db.collection('tenants').add(tenant.toFirestore());
  }

  Future<void> updateTenantPhotoUrl(String tenantId, String photoUrl) {
    return _db
        .collection('tenants')
        .doc(tenantId)
        .update({'photoUrl': photoUrl});
  }

  Stream<TenantModel> getTenantStream(String tenantId) {
    return _db
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .where((doc) => doc.exists && doc.data() != null)
        .map((doc) => TenantModel.fromFirestore(doc));
  }

  Future<TenantModel?> getTenantFuture(String tenantId) async {
    final doc = await _db.collection('tenants').doc(tenantId).get();
    if (!doc.exists) return null;
    return TenantModel.fromFirestore(doc);
  }

  Stream<List<TenancyHistoryModel>> getTenancyHistory(
      String propertyId, String unitId) {
    return _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(unitId)
        .collection('tenancyHistory')
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TenancyHistoryModel.fromFirestore(doc))
            .toList());
  }

  Future<void> updateTenant(TenantModel tenant) {
    return _db
        .collection('tenants')
        .doc(tenant.id)
        .set(tenant.toFirestore(), SetOptions(merge: true));
  }

  Future<void> deleteTenant(String tenantId) async {
    final tenantRef = _db.collection('tenants').doc(tenantId);
    final tenantSnapshot = await tenantRef.get();
    final tenantData = tenantSnapshot.data();

    if (tenantData != null && tenantData['isAssignedToUnit'] == true) {
      throw Exception(
          'Cannot delete a tenant who is currently assigned to a unit. Please unassign them first.');
    }

    await tenantRef.delete();
  }

  // Transactions
  Future<void> addTransaction(TransactionModel transaction) {
    developer.log('Adding transaction: ${transaction.toFirestore()}');
    return _db.collection('transactions').add(transaction.toFirestore());
  }

  Future<void> updateTransaction(TransactionModel transaction) {
    return _db
        .collection('transactions')
        .doc(transaction.id)
        .update(transaction.toFirestore());
  }

  Future<void> deleteTransaction(String transactionId) {
    return _db.collection('transactions').doc(transactionId).delete();
  }

  Stream<List<TransactionModel>> getTransactionsForUnit(String unitId, String propertyId) {
    // Query by propertyId (which the security rules allow via hasPropertyAccess)
    // and filter to the unit in memory. A unitId-only query constrains neither
    // ownerId nor propertyId, so Firestore rejects it as an unauthorized list.
    return _db
        .collection('transactions')
        .where('propertyId', isEqualTo: propertyId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => TransactionModel.fromFirestore(doc))
          .where((tx) => tx.unitId == unitId)
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    }).onErrorReturn(<TransactionModel>[]);
  }

  Stream<List<TransactionModel>> allTransactions(String ownerId) {
    return getProperties(ownerId).switchMap((properties) {
      if (properties.isEmpty) return Stream.value(<TransactionModel>[]);
      final streams = properties.map((prop) => _db
          .collection('transactions')
          .where('propertyId', isEqualTo: prop.id)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => TransactionModel.fromFirestore(doc))
              .toList()));
      return CombineLatestStream.list(streams).map((listOfLists) {
        final list = listOfLists.expand((x) => x).toList();
        list.sort((a, b) => b.date.compareTo(a.date));
        return list;
      });
    });
  }

  // Tenancy History
  Stream<List<DetailedTenancyHistoryModel>> getTenantHistory(String unitId) {
    return _db
        .collectionGroup('tenancyHistory')
        .where('unitId', isEqualTo: unitId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final tenantIds = snapshot.docs
          .map((doc) => doc.data()['tenantId'] as String)
          .toSet()
          .toList();
      if (tenantIds.isEmpty) return [];

      final tenantsSnapshot = await _db
          .collection('tenants')
          .where(FieldPath.documentId, whereIn: tenantIds)
          .get();
      final tenants = tenantsSnapshot.docs
          .map((doc) => TenantModel.fromFirestore(doc))
          .toList();
      final tenantMap = {for (var tenant in tenants) tenant.id: tenant};

      return snapshot.docs
          .map((doc) {
            final history = TenancyHistoryModel.fromFirestore(doc);
            final tenant = tenantMap[history.tenantId];
            return tenant != null
                ? DetailedTenancyHistoryModel(tenant: tenant, history: history)
                : null;
          })
          .whereType<DetailedTenancyHistoryModel>()
          .toList();
    });
  }

  // Explicit Rent Record Sync
  Future<void> ensureRentRecordsExist(String ownerId) async {
    developer.log('ensureRentRecordsExist: checking for $ownerId');
    final units = await allUnits(ownerId).first;
    final tenants = await getAllTenants(ownerId).first;
    final tenantMap = {for (var t in tenants) t.id: t};

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Annual rent-increase notifications are non-critical. A failure here (e.g. a
    // missing composite index or a transient permission error) must never abort
    // core rent-record generation, otherwise recently past-due tenants silently
    // disappear from the dashboard's pending/upcoming list.
    try {
      await _checkAnnualRentIncreases(ownerId, tenants, units);
    } catch (e) {
      developer.log('Annual rent increase check failed (non-critical): $e');
    }

    // Continue each tenant's ledger from their latest rent month so months are
    // not skipped when the app isn't opened for a while (bounded look-back).
    final lookbackLimit = DateTime(now.year, now.month - 12, 1);
    final horizon = today.add(const Duration(days: 7)); // dues appear 7 days early
    final currentMonthStart = DateTime(now.year, now.month, 1);
    final toCreate = <RentRecordModel>[];
    final rentFixes = _db.batch();
    var hasRentFixes = false;

    for (final unit in units) {
      final tenantId = unit.currentTenantId;
      if (tenantId == null || tenantId.isEmpty) continue;
      final tenant = tenantMap[tenantId];
      if (tenant == null || tenant.status != TenantStatus.active) continue;

      final trackingStartDate =
          tenant.rentTrackingStartDate ?? tenant.moveInDate;
      final frequency = unit.rentFrequency;

      // Query by propertyId so co-owners pass the security rules and see the
      // same records as the primary owner (records store the primary ownerId).
      final existingSnap = await _db
          .collection('rentRecords')
          .where('propertyId', isEqualTo: unit.propertyId)
          .where('unitId', isEqualTo: unit.id)
          .get();
      final existingRecords = existingSnap.docs
          .map((doc) => RentRecordModel.fromFirestore(doc))
          .toList();
      final coveredKeys = existingRecords
          .where((r) =>
              r.tenantId == tenant.id &&
              RentSchedule.isRecurringRentTitle(r.title))
          .map((r) => r.periodKey)
          .toSet();
      // A prorated stub covers the days before its own due date only.
      final proratedDueDates = existingRecords
          .where((r) => r.tenantId == tenant.id && r.title == 'Prorated Rent')
          .map((r) => r.dueDate)
          .toList();

      // Older versions could create a second rent record for the same period
      // (e.g. when a co-owner opened the app), so a paid period reappeared as
      // due. Remove only untouched duplicate copies.
      final duplicateIds = duplicateMonthlyRentIds(
          existingRecords.where((r) => r.tenantId == tenant.id).toList());
      for (final id in duplicateIds) {
        rentFixes.delete(_db.collection('rentRecords').doc(id));
        hasRentFixes = true;
      }

      // Heal current/future dues still carrying an outdated rent amount.
      for (final r in existingRecords) {
        if (RentSchedule.isRecurringRentTitle(r.title) &&
            !duplicateIds.contains(r.id) &&
            r.status == RentStatus.pending &&
            r.paidAmount == 0 &&
            !r.dueDate.isBefore(currentMonthStart) &&
            unit.monthlyRent > 0 &&
            r.amount != unit.monthlyRent) {
          rentFixes.update(_db.collection('rentRecords').doc(r.id),
              {'amount': unit.monthlyRent});
          hasRentFixes = true;
        }
      }

      // Continue after the last covered period; a 'yyyy-MM' key covers the
      // whole month, a 'yyyy-MM-dd' key covers that day.
      var from = trackingStartDate;
      if (coveredKeys.isNotEmpty) {
        final coveredEnds = coveredKeys.map((key) {
          if (key.length == 7) {
            final m = DateFormat('yyyy-MM').parse(key);
            return DateTime(m.year, m.month + 1, 1);
          }
          final d = DateFormat('yyyy-MM-dd').parse(key);
          return DateTime(d.year, d.month, d.day + 1);
        });
        final afterLatest = coveredEnds.reduce((a, b) => a.isAfter(b) ? a : b);
        if (afterLatest.isAfter(from)) from = afterLatest;
        if (from.isBefore(lookbackLimit)) from = lookbackLimit;
      } else {
        // No ledger yet: don't back-bill history, start from last month.
        final previousMonth = DateTime(now.year, now.month - 1, 1);
        if (from.isBefore(previousMonth)) from = previousMonth;
      }

      final dueDates = RentSchedule.dueDates(
        frequency: frequency,
        anchor: trackingStartDate,
        dueDay: unit.rentDueDate,
        from: from,
        until: horizon,
      );
      for (final dueDate in dueDates) {
        final key = RentSchedule.periodKey(frequency, dueDate);
        if (coveredKeys.contains(key)) continue;
        final coveredByProration = proratedDueDates.any((p) =>
            dueDate.isBefore(p) &&
            !dueDate.isBefore(p.subtract(const Duration(days: 31))));
        if (coveredByProration) continue;
        toCreate.add(RentRecordModel(
          id: 'rent_${unit.id}_${tenant.id}_$key',
          tenantId: tenant.id,
          propertyId: unit.propertyId,
          unitId: unit.id,
          ownerId: tenant.ownerId,
          amount: unit.monthlyRent,
          month: DateFormat('yyyy-MM').format(dueDate),
          period: key,
          status: RentStatus.pending,
          dueDate: dueDate,
          title: frequency.recordTitle,
        ));
      }
    }

    if (hasRentFixes) {
      try {
        await rentFixes.commit();
      } catch (e) {
        developer.log('ensureRentRecordsExist: rent amount sync failed: $e');
      }
    }

    for (final record in toCreate) {
      final ref = _db.collection('rentRecords').doc(record.id);
      try {
        // Create-if-absent: never overwrite an existing (possibly paid) record.
        await _db.runTransaction((tx) async {
          final snap = await tx.get(ref);
          if (!snap.exists) tx.set(ref, record.toFirestore());
        });
      } catch (e) {
        developer.log('ensureRentRecordsExist: failed to create ${record.id}: $e');
      }
    }
  }

  // Action Center Items (Source of Truth: rent_records)
  Stream<List<ActionItem>> getActionItems(String ownerId) {
    return CombineLatestStream.combine4(
      getAllRentRecords(ownerId),
      getAllTenants(ownerId),
      getProperties(ownerId),
      allUnits(ownerId),
      (List<RentRecordModel> records, tenants, properties, units) {
        return buildActionItems(
          records: records,
          tenants: tenants,
          properties: properties,
          units: units,
          ownerId: ownerId,
        );
      },
    );
  }

  Future<void> recordRentPayment({
    required ActionItem item,
    required String ownerId,
    DateTime? paymentDate,
  }) async {
    if (item.rentRecordId == null) return;

    final batch = _db.batch();
    final pDate = paymentDate ?? DateTime.now();

    // 1. Update Rent Record to Paid
    final recordRef = _db.collection('rentRecords').doc(item.rentRecordId);
    batch.update(recordRef, {
      'status': 'paid',
      'paidAmount': FieldValue.increment(item.amount),
      'paymentDate': Timestamp.fromDate(pDate),
    });

    // 2. Create Transaction for financial tracking
    final txRef = _db.collection('transactions').doc();
    final transaction = TransactionModel(
      id: txRef.id,
      unitId: item.unitId,
      propertyId: item.propertyId,
      ownerId: ownerId,
      tenantId: item.tenant.id,
      description: 'Payment for ${item.title} (${item.month})',
      amount: item.amount,
      date: pDate,
      type: TransactionType.income,
      month: item.month,
      category: TxCategory.rent,
    );
    batch.set(txRef, transaction.toFirestore());

    await batch.commit();
  }

  /// Records a full or partial payment against a specific rent record.
  ///
  /// Adds [paymentAmount] to the record's paid total, flips the status to
  /// paid/partial accordingly, and writes a matching income transaction so the
  /// portfolio's collected total stays in sync. Returns the updated record.
  static String _paymentCategory(RentRecordModel r) =>
      r.title == 'Late Fee' ? TxCategory.lateFee : TxCategory.rent;

  /// Records security deposit money received from a tenant.
  Future<void> recordDepositReceived({
    required TenantModel tenant,
    required double amount,
    DateTime? date,
  }) => _recordDepositMovement(tenant, amount, date, received: true);

  /// Records security deposit money returned to a tenant.
  Future<void> recordDepositRefund({
    required TenantModel tenant,
    required double amount,
    DateTime? date,
  }) => _recordDepositMovement(tenant, amount, date, received: false);

  Future<void> _recordDepositMovement(
      TenantModel tenant, double amount, DateTime? date, {required bool received}) async {
    if (amount <= 0) throw Exception('Amount must be greater than zero.');
    if (!received && amount > tenant.depositAvailable + 0.01) {
      throw Exception('Refund is more than the deposit currently held.');
    }
    final when = date ?? DateTime.now();
    final batch = _db.batch();
    final txRef = _db.collection('transactions').doc();
    batch.set(
        txRef,
        TransactionModel(
          id: txRef.id,
          unitId: tenant.assignedUnitId,
          propertyId: tenant.propertyId,
          ownerId: tenant.ownerId,
          tenantId: tenant.id,
          description: received
              ? 'Security deposit received from ${tenant.name}'
              : 'Security deposit refunded to ${tenant.name}',
          amount: amount,
          date: when,
          type: received ? TransactionType.income : TransactionType.expense,
          category: received ? TxCategory.depositReceived : TxCategory.depositRefund,
        ).toFirestore());
    batch.update(_db.collection('tenants').doc(tenant.id), {
      received ? 'depositReceived' : 'depositRefunded': FieldValue.increment(amount),
    });
    await batch.commit();
  }

  Future<RentRecordModel> recordRentRecordPayment({
    required RentRecordModel record,
    required double paymentAmount,
    required String ownerId,
    DateTime? paymentDate,
    String? paymentMethod,
    String? notes,
  }) async {
    final pDate = paymentDate ?? DateTime.now();
    final newPaid = record.paidAmount + paymentAmount;
    // Small tolerance so floating-point rounding doesn't leave a paid record "partial".
    final fullyPaid = newPaid + 0.01 >= record.amount;
    final newStatus = fullyPaid ? RentStatus.paid : RentStatus.partial;

    final batch = _db.batch();

    final recordRef = _db.collection('rentRecords').doc(record.id);
    batch.update(recordRef, {
      'paidAmount': newPaid,
      'status': newStatus.toString().split('.').last,
      'paymentDate': Timestamp.fromDate(pDate),
      if (paymentMethod != null && paymentMethod.isNotEmpty) 'paymentMethod': paymentMethod,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });

    final txRef = _db.collection('transactions').doc();
    final transaction = TransactionModel(
      id: txRef.id,
      unitId: record.unitId,
      propertyId: record.propertyId,
      ownerId: ownerId,
      tenantId: record.tenantId,
      description: 'Payment for ${record.title} (${record.month})',
      amount: paymentAmount,
      date: pDate,
      type: TransactionType.income,
      month: record.month,
      category: _paymentCategory(record),
    );
    batch.set(txRef, transaction.toFirestore());

    await batch.commit();

    return record.copyWith(
      paidAmount: newPaid,
      status: newStatus,
      paymentDate: pDate,
      paymentMethod: paymentMethod ?? record.paymentMethod,
      notes: notes ?? record.notes,
    );
  }

  /// Marks the given rent records fully paid (record id -> date received),
  /// writing one income transaction per record for its remaining balance.
  /// Already-paid records are skipped. Returns the number marked paid.
  Future<int> recordRentPaymentForIds({
    required Map<String, DateTime> paymentDates,
    required String ownerId,
  }) async {
    if (paymentDates.isEmpty) return 0;
    final snaps = await Future.wait(paymentDates.keys
        .map((id) => _db.collection('rentRecords').doc(id).get()));

    // A batch allows 500 writes; each record uses 2.
    final batches = <WriteBatch>[];
    var count = 0;

    for (final snap in snaps) {
      if (!snap.exists) continue;
      final record = RentRecordModel.fromFirestore(snap);
      if (record.status == RentStatus.paid) continue;
      if (count % 200 == 0) batches.add(_db.batch());
      final batch = batches.last;
      final ref = snap.reference;
      final pDate = paymentDates[snap.id]!;

      final remaining = record.outstanding > 0 ? record.outstanding : record.amount;
      batch.update(ref, {
        'status': 'paid',
        'paidAmount': record.amount,
        'paymentDate': Timestamp.fromDate(pDate),
      });

      final txRef = _db.collection('transactions').doc();
      final transaction = TransactionModel(
        id: txRef.id,
        unitId: record.unitId,
        propertyId: record.propertyId,
        ownerId: ownerId,
        tenantId: record.tenantId,
        description: 'Payment for ${record.title} (${record.month})',
        amount: remaining,
        date: pDate,
        type: TransactionType.income,
        month: record.month,
        category: _paymentCategory(record),
      );
      batch.set(txRef, transaction.toFirestore());
      count++;
    }

    // The writes are applied locally right away; commit() only waits for the
    // server ack, which can stall on a poor connection. The SDK keeps syncing
    // in the background, so don't hold the UI hostage to it.
    await Future.wait(batches.map((b) => b.commit()))
        .timeout(const Duration(seconds: 15));
    return count;
  }

  /// Adds a one-off late fee for an overdue rent record as its own line so it
  /// shows up in dues and can be collected independently. Refuses to add a
  /// second late fee for the same unit and rent period to avoid double-charging.
  Future<void> applyLateFeeToRecord({
    required RentRecordModel record,
    required double feeAmount,
  }) async {
    if (feeAmount <= 0) {
      throw Exception('Late fee must be greater than zero.');
    }

    // propertyId-scoped so the query passes the rules for co-owners too.
    final existing = await _db
        .collection('rentRecords')
        .where('propertyId', isEqualTo: record.propertyId)
        .where('unitId', isEqualTo: record.unitId)
        .get();
    final alreadyApplied = existing.docs
        .map((d) => RentRecordModel.fromFirestore(d))
        .any((r) => r.title == 'Late Fee' && r.periodKey == record.periodKey);
    if (alreadyApplied) {
      throw Exception('A late fee has already been applied for this rent period.');
    }

    final ref = _db.collection('rentRecords').doc();
    final feeRecord = RentRecordModel(
      id: ref.id,
      tenantId: record.tenantId,
      propertyId: record.propertyId,
      unitId: record.unitId,
      ownerId: record.ownerId,
      amount: feeAmount,
      month: record.month,
      period: record.periodKey,
      status: RentStatus.pending,
      dueDate: DateTime.now(),
      title: 'Late Fee',
      notes: 'Late fee for ${record.title} (${record.periodKey})',
    );
    await ref.set(feeRecord.toFirestore());
  }

  Future<void> assignTenantToUnit({
    required String unitId,
    required String tenantId,
    required String propertyId,
    required String ownerId,
    double? proratedAmount,
    DateTime? proratedDueDate,
  }) async {
    final batch = _db.batch();

    final tenancyHistoryRef = _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(unitId)
        .collection('tenancyHistory')
        .doc();

    final newTenancyRecord = TenancyHistoryModel(
      id: tenancyHistoryRef.id,
      unitId: unitId,
      tenantId: tenantId,
      startDate: DateTime.now(),
    );
    batch.set(tenancyHistoryRef, newTenancyRecord.toMap());

    final unitRef = _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(unitId);
    batch.update(unitRef, {
      'currentTenantId': tenantId,
      'currentTenancyHistoryId': tenancyHistoryRef.id,
      'status': 'occupied',
    });

    final tenantRef = _db.collection('tenants').doc(tenantId);
    batch.update(tenantRef, {
      'isAssignedToUnit': true,
      'propertyId': propertyId,
      'assignedUnitId': unitId,
    });

    // Create Prorated Rent record if provided
    if (proratedAmount != null && proratedAmount > 0) {
      final rentRecordRef = _db.collection('rentRecords').doc();
      final proratedRecord = RentRecordModel(
        id: rentRecordRef.id,
        tenantId: tenantId,
        propertyId: propertyId,
        unitId: unitId,
        ownerId: ownerId,
        amount: proratedAmount,
        month: DateFormat('yyyy-MM').format(proratedDueDate ?? DateTime.now()),
        status: RentStatus.pending,
        dueDate: proratedDueDate ?? DateTime.now(),
        title: 'Prorated Rent',
        notes: 'Prorated rent for partial month',
      );
      batch.set(rentRecordRef, proratedRecord.toFirestore());
    }

    await batch.commit();

    // Trigger rent record sync for the owner
    await ensureRentRecordsExist(ownerId);
  }

  /// IDs of redundant "Monthly Rent" records for one tenant: per month, keeps
  /// a paid/partial record if any (else one untouched copy) and returns only
  /// untouched pending duplicates (nothing paid), so no payment is ever lost.
  static List<String> duplicateMonthlyRentIds(List<RentRecordModel> records) {
    final byPeriod = <String, List<RentRecordModel>>{};
    for (final r in records.where((r) => RentSchedule.isRecurringRentTitle(r.title))) {
      byPeriod.putIfAbsent(r.periodKey, () => []).add(r);
    }
    final toDelete = <String>[];
    for (final group in byPeriod.values) {
      if (group.length < 2) continue;
      bool untouched(RentRecordModel r) =>
          r.status == RentStatus.pending && r.paidAmount == 0;
      final touched = group.where((r) => !untouched(r)).toList();
      final candidates = group.where(untouched).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      // Keep one untouched copy only when nothing in the month was paid.
      final keep = touched.isEmpty ? 1 : 0;
      toDelete.addAll(candidates.skip(keep).map((r) => r.id));
    }
    return toDelete;
  }

  /// Splits [deposit] across [unpaid] dues oldest-first.
  /// Returns recordId -> amount applied (only records that receive money).
  static Map<String, double> allocateDeposit(
      List<RentRecordModel> unpaid, double deposit) {
    final sorted = [...unpaid]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    var remaining = deposit;
    final allocation = <String, double>{};
    for (final r in sorted) {
      if (remaining <= 0) break;
      final due = r.outstanding;
      if (due <= 0) continue;
      final applied = remaining < due ? remaining : due;
      allocation[r.id] = double.parse(applied.toStringAsFixed(2));
      remaining -= applied;
    }
    return allocation;
  }

  Future<MoveOutSummary> unassignTenantFromUnit({
    required String unitId,
    required String tenantId,
    required String propertyId,
    required String ownerId,
    bool applyDeposit = true,
  }) async {
    final batch = _db.batch();

    final unitRef = _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(unitId);
    final unitSnapshot = await unitRef.get();
    final unitData = unitSnapshot.data();

    if (unitData == null || unitData['currentTenantId'] != tenantId) {
      return MoveOutSummary.empty;
    }

    final tenancyHistoryId = unitData['currentTenancyHistoryId'];
    final tenantDoc = await _db.collection('tenants').doc(tenantId).get();
    final tenant = TenantModel.fromFirestore(tenantDoc);
    final tenantRef = _db.collection('tenants').doc(tenantId);

    // propertyId-scoped so the query passes the rules for owners and co-owners.
    final recordsSnap = await _db
        .collection('rentRecords')
        .where('propertyId', isEqualTo: propertyId)
        .where('tenantId', isEqualTo: tenantId)
        .get();
    final unpaid = recordsSnap.docs
        .map((doc) => RentRecordModel.fromFirestore(doc))
        .where((r) => r.unitId == unitId && r.status != RentStatus.paid)
        .toList();
    final totalDue = unpaid.fold<double>(0, (sum, r) => sum + r.outstanding);

    final allocation = applyDeposit
        ? allocateDeposit(unpaid, tenant.depositAvailable)
        : <String, double>{};
    final depositApplied =
        allocation.values.fold<double>(0, (sum, v) => sum + v);
    final now = DateTime.now();

    for (final r in unpaid) {
      final applied = allocation[r.id];
      if (applied == null) continue;
      final newPaid = r.paidAmount + applied;
      final fullyPaid = newPaid + 0.01 >= r.amount;
      batch.update(_db.collection('rentRecords').doc(r.id), {
        'paidAmount': newPaid,
        'status': fullyPaid ? 'paid' : 'partial',
        'paymentDate': Timestamp.fromDate(now),
        'paymentMethod': 'Security Deposit',
      });
      final txRef = _db.collection('transactions').doc();
      batch.set(
          txRef,
          TransactionModel(
            id: txRef.id,
            unitId: unitId,
            propertyId: propertyId,
            ownerId: tenant.ownerId,
            tenantId: tenantId,
            description: 'Security deposit applied to ${r.title} (${r.month})',
            amount: applied,
            date: now,
            type: TransactionType.income,
            month: r.month,
            category: _paymentCategory(r),
          ).toFirestore());
    }
    if (depositApplied > 0) {
      batch.update(tenantRef, {'depositApplied': FieldValue.increment(depositApplied)});
    }

    final summary = MoveOutSummary(
      totalDue: totalDue,
      depositApplied: depositApplied,
      remainingDue: totalDue - depositApplied,
      depositRefundDue: (tenant.depositAvailable - depositApplied)
          .clamp(0.0, double.infinity)
          .toDouble(),
    );

    if (tenancyHistoryId != null) {
      batch.update(unitRef.collection('tenancyHistory').doc(tenancyHistoryId), {
        'endDate': Timestamp.fromDate(now),
        'depositApplied': summary.depositApplied,
        'depositRefundDue': summary.depositRefundDue,
        'remainingDue': summary.remainingDue,
      });
    }

    batch.update(unitRef, {
      'currentTenantId': null,
      'currentTenancyHistoryId': null,
      'status': 'vacant',
      'lastVacatedDate': Timestamp.now(),
    });

    final propertiesSnap = await _db
        .collection('properties')
        .where('ownerId', isEqualTo: tenant.ownerId)
        .get();
    bool assignedElsewhere = false;
    for (var propDoc in propertiesSnap.docs) {
      final unitsSnap = await propDoc.reference.collection('units').get();
      for (var uDoc in unitsSnap.docs) {
        if (uDoc.id != unitId && uDoc.data()['currentTenantId'] == tenantId) {
          assignedElsewhere = true;
          break;
        }
      }
      if (assignedElsewhere) break;
    }

    if (!assignedElsewhere) {
      batch.update(tenantRef, {
        'isAssignedToUnit': false,
        'status': TenantStatus.past.toString(),
      });
    }

    await batch.commit();
    return summary;
  }

  Future<void> addPropertyExpense({
    required String propertyId,
    required String ownerId,
    required double totalAmount,
    required String description,
    required List<String> unitIds,
    required String month,
    bool billToTenants = false,
  }) async {
    if (unitIds.isEmpty) return;
    // Rounded to cents so split amounts don't accumulate floating-point drift.
    final perUnitAmount = double.parse((totalAmount / unitIds.length).toStringAsFixed(2));
    final expenseDate = DateFormat('yyyy-MM').parse(month);
    final transactionDate = DateTime(expenseDate.year, expenseDate.month, 1);

    final batch = _db.batch();

    // 1. Create Expense Transactions (Real money out)
    for (final uid in unitIds) {
      final ref = _db.collection('transactions').doc();
      final transaction = TransactionModel(
        id: ref.id,
        unitId: uid,
        propertyId: propertyId,
        ownerId: ownerId,
        description: '$description (Expense)',
        amount: perUnitAmount,
        date: transactionDate,
        type: TransactionType.expense,
        month: month,
      );
      batch.set(ref, transaction.toFirestore());
    }

    // 2. If billable, create RentRecordModel entries (Money expected in)
    if (billToTenants) {
      // We need to find the tenants for these units
      final unitsSnap = await _db
          .collection('properties')
          .doc(propertyId)
          .collection('units')
          .get();
      final unitMap = {
        for (var doc in unitsSnap.docs) doc.id: UnitModel.fromFirestore(doc)
      };

      for (final uid in unitIds) {
        final unit = unitMap[uid];
        if (unit != null && unit.currentTenantId != null) {
          final recordRef = _db.collection('rentRecords').doc();
          final record = RentRecordModel(
            id: recordRef.id,
            tenantId: unit.currentTenantId!,
            propertyId: propertyId,
            unitId: uid,
            ownerId: ownerId,
            amount: perUnitAmount,
            month: month,
            status: RentStatus.pending,
            dueDate: transactionDate
                .add(const Duration(days: 14)), // Default 2 weeks to pay
            title: description,
          );
          batch.set(recordRef, record.toFirestore());
        }
      }
    }

    await batch.commit();
  }

  Stream<List<RentRecordModel>> getRecentRentRecords(String ownerId) {
    return _db
        .collection('rentRecords')
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('dueDate', descending: true)
        .limit(20)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => RentRecordModel.fromFirestore(doc))
            .toList());
  }

  Future<void> recordTransaction({
    required String propertyId,
    required String unitId,
    required String tenantId,
    required double amount,
    required String description,
    required String type,
    required String month,
    DateTime? date,
  }) async {
    final ref = _db.collection('transactions').doc();
    final transaction = TransactionModel(
      id: ref.id,
      unitId: unitId,
      propertyId: propertyId,
      ownerId: currentOwnerId,
      tenantId: tenantId,
      description: description,
      amount: amount,
      date: date ?? DateTime.now(),
      type: type == 'income' ? TransactionType.income : TransactionType.expense,
      month: month,
    );
    await ref.set(transaction.toFirestore());
  }

  // Notifications & Annual Rent Increase
  Future<void> _checkAnnualRentIncreases(
      String ownerId, List<TenantModel> tenants, List<UnitModel> units) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final unitMap = {for (var u in units) u.id: u};
    final batch = _db.batch();
    bool hasChanges = false;

    Future<bool> alreadyNotified(NotificationType type, String tenantId, String dateKey, String dateIso) async {
      final q = await _db
          .collection('notifications')
          .where('ownerId', isEqualTo: ownerId)
          .where('type', isEqualTo: type.name)
          .where('data.tenantId', isEqualTo: tenantId)
          .where(dateKey, isEqualTo: dateIso)
          .limit(1)
          .get();
      return q.docs.isNotEmpty;
    }

    for (var tenant in tenants) {
      if (tenant.status != TenantStatus.active) continue;
      final unit = unitMap[tenant.assignedUnitId] ??
          units.where((u) => u.currentTenantId == tenant.id).firstOrNull;
      if (unit == null || unit.currentTenantId != tenant.id) continue;

      // Rent increase, on the unit's own schedule and percentage.
      final increaseStart = tenant.rentTrackingStartDate ?? tenant.moveInDate;
      final expectedIncreaseDate = unit.rentIncreasePercent > 0
          ? RentSchedule.lastAnniversary(
              increaseStart, unit.rentIncreaseIntervalMonths, today)
          : null;
      if (expectedIncreaseDate != null &&
          (tenant.lastRentIncreaseDate == null ||
              tenant.lastRentIncreaseDate!.isBefore(expectedIncreaseDate)) &&
          !await alreadyNotified(NotificationType.rentIncrease, tenant.id,
              'data.expectedIncreaseDate', expectedIncreaseDate.toIso8601String())) {
        final currentRent = unit.monthlyRent;
        final newRent = double.parse(
            (currentRent * (1 + unit.rentIncreasePercent / 100)).toStringAsFixed(2));
        final pct = unit.rentIncreasePercent.toStringAsFixed(
            unit.rentIncreasePercent % 1 == 0 ? 0 : 1);
        final ref = _db.collection('notifications').doc();
        batch.set(
            ref,
            NotificationModel(
              id: ref.id,
              ownerId: ownerId,
              title: 'Rent Increase Due',
              body:
                  '${tenant.name}: a $pct% increase from ${AppFormat.money(currentRent)} to ${AppFormat.money(newRent)} was due on ${AppFormat.date(expectedIncreaseDate)}.',
              type: NotificationType.rentIncrease,
              data: {
                'tenantId': tenant.id,
                'propertyId': unit.propertyId,
                'unitId': unit.id,
                'currentRent': currentRent,
                'proposedRent': newRent,
                'expectedIncreaseDate': expectedIncreaseDate.toIso8601String(),
              },
              createdAt: DateTime.now(),
            ).toFirestore());
        hasChanges = true;
      }

      // Lease renewal, 30 days before the current lease term ends.
      if (unit.leaseTermMonths > 0) {
        final leaseEnd = RentSchedule.nextAnniversary(
            tenant.moveInDate, unit.leaseTermMonths,
            today.subtract(const Duration(days: 1)));
        if (leaseEnd != null &&
            !leaseEnd.isAfter(today.add(const Duration(days: 30))) &&
            !await alreadyNotified(NotificationType.leaseRenewal, tenant.id,
                'data.leaseEndDate', leaseEnd.toIso8601String())) {
          final ref = _db.collection('notifications').doc();
          batch.set(
              ref,
              NotificationModel(
                id: ref.id,
                ownerId: ownerId,
                title: 'Lease Renewal Coming Up',
                body:
                    '${tenant.name}\'s lease for Unit ${unit.unitNumber} ends on ${AppFormat.date(leaseEnd)}. Renew or plan the move-out.',
                type: NotificationType.leaseRenewal,
                data: {
                  'tenantId': tenant.id,
                  'propertyId': unit.propertyId,
                  'unitId': unit.id,
                  'leaseEndDate': leaseEnd.toIso8601String(),
                },
                createdAt: DateTime.now(),
              ).toFirestore());
          hasChanges = true;
        }
      }
    }

    if (hasChanges) {
      await batch.commit();
      developer.log('Generated rent increase / lease renewal notifications.');
    }
  }

  Stream<List<NotificationModel>> getNotifications(String ownerId) {
    return _db
        .collection('notifications')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => NotificationModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    await _db
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> applyRentIncrease(NotificationModel notification) async {
    if (notification.type != NotificationType.rentIncrease) return;

    final data = notification.data;
    final tenantId = data['tenantId'] as String;
    final unitId = data['unitId'] as String;
    final propertyId = data['propertyId'] as String;
    final proposedRent = (data['proposedRent'] as num).toDouble();
    final expectedIncreaseDate = DateTime.parse(data['expectedIncreaseDate']);

    final batch = _db.batch();

    // Update Unit Rent
    final unitRef = _db
        .collection('properties')
        .doc(propertyId)
        .collection('units')
        .doc(unitId);
    batch.update(unitRef, {'monthlyRent': proposedRent});

    // Update Tenant
    final tenantRef = _db.collection('tenants').doc(tenantId);
    batch.update(tenantRef, {
      'rentAmount': proposedRent,
      'lastRentIncreaseDate': Timestamp.fromDate(expectedIncreaseDate)
    });

    // Mark Notification as read/accepted
    final notifRef = _db.collection('notifications').doc(notification.id);
    batch.update(notifRef, {'isRead': true});

    await batch.commit();
    await _syncPendingRentAmounts(
        propertyId: propertyId, unitId: unitId, newRent: proposedRent);
  }

  Stream<List<MaintenanceContact>> getNearbyMaintenanceContacts(
      String city, String excludePropertyId) {
    return _db
        .collection('properties')
        .where('city', isEqualTo: city)
        .snapshots()
        .map((snap) {
      List<MaintenanceContact> nearby = [];
      for (var doc in snap.docs) {
        if (doc.id == excludePropertyId) continue;
        final prop = PropertyModel.fromFirestore(doc);
        nearby.addAll(prop.maintenanceContacts);
      }
      return nearby;
    });
  }
}
