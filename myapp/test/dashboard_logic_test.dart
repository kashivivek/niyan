import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:myapp/models/property_model.dart';
import 'package:myapp/models/rent_record_model.dart';
import 'package:myapp/models/rent_status.dart';
import 'package:myapp/models/tenant_model.dart';
import 'package:myapp/models/unit_model.dart';
import 'package:myapp/services/database_service.dart';

void main() {
  test('groups pending dues by tenant and uses each record\'s own balance', () {
    final now = DateTime.now();
    final firstDueDate = now.subtract(const Duration(days: 10));
    final secondDueDate = now.add(const Duration(days: 3));
    final tenant = TenantModel(
      id: 'tenant-1',
      name: 'Asha Patel',
      ownerId: 'owner-1',
      propertyId: 'property-1',
      assignedUnitId: 'unit-1',
      dueDate: firstDueDate,
      moveInDate: DateTime(2025, 1, 1),
      rentAmount: 12000,
    );

    final unit = UnitModel(
      id: 'unit-1',
      propertyId: 'property-1',
      ownerId: 'owner-1',
      unitNumber: 'A-101',
      monthlyRent: 15000,
      rentDueDate: 10,
      sqft: 600,
      bedrooms: 2,
      bathrooms: 2,
      status: 'occupied',
      currentTenantId: 'tenant-1',
    );

    final property = PropertyModel(
      id: 'property-1',
      name: 'Sunrise Apartments',
      address: 'MG Road',
      city: 'Bengaluru',
      type: PropertyType.flat,
      ownerId: 'owner-1',
      coOwnerIds: const ['owner-2'],
    );

    final records = [
      RentRecordModel(
        id: 'r1',
        tenantId: 'legacy-tenant-id',
        propertyId: 'property-1',
        unitId: 'unit-1',
        ownerId: 'owner-1',
        amount: 12000,
        month: DateFormat('yyyy-MM').format(firstDueDate),
        status: RentStatus.pending,
        dueDate: firstDueDate,
        title: 'Monthly Rent',
      ),
      RentRecordModel(
        id: 'r2',
        tenantId: 'tenant-1',
        propertyId: 'property-1',
        unitId: 'unit-1',
        ownerId: 'owner-1',
        amount: 12000,
        month: DateFormat('yyyy-MM').format(secondDueDate),
        status: RentStatus.pending,
        dueDate: secondDueDate,
        title: 'Monthly Rent',
      ),
    ];

    final items = DatabaseService.buildActionItems(
      records: records,
      tenants: [tenant],
      properties: [property],
      units: [unit],
    );

    expect(items.length, 1);
    expect(items.first.tenant.name, 'Asha Patel');
    // Billed amounts, not the unit's live rent, so the total matches what gets recorded.
    expect(items.first.amount, 24000);
    expect(items.first.records.map((r) => r.id), ['r1', 'r2']);
    expect(items.first.month, contains(DateFormat('MMM yyyy').format(firstDueDate)));
    expect(items.first.month, contains(DateFormat('MMM yyyy').format(secondDueDate)));
  });

  RentRecordModel rec(String id, DateTime due,
          {double amount = 1000, double paid = 0, RentStatus status = RentStatus.pending, String title = 'Monthly Rent'}) =>
      RentRecordModel(
        id: id,
        tenantId: 't1',
        propertyId: 'p1',
        unitId: 'u1',
        ownerId: 'o1',
        amount: amount,
        paidAmount: paid,
        month: DateFormat('yyyy-MM').format(due),
        status: status,
        dueDate: due,
        title: title,
      );

  final tenant = TenantModel(
    id: 't1',
    name: 'Ravi',
    ownerId: 'o1',
    propertyId: 'p1',
    assignedUnitId: 'u1',
    dueDate: DateTime(2026, 1, 5),
    moveInDate: DateTime(2025, 1, 1),
  );

  test('excludes paid dues and shows only the remaining balance of partial dues', () {
    final now = DateTime.now();
    final items = DatabaseService.buildActionItems(
      records: [
        rec('paid', now.subtract(const Duration(days: 40)), status: RentStatus.paid),
        rec('partial', now.subtract(const Duration(days: 10)), paid: 400, status: RentStatus.partial),
      ],
      tenants: [tenant],
      properties: const [],
      units: const [],
    );

    expect(items.length, 1);
    expect(items.first.rentRecordIds, ['partial']);
    expect(items.first.amount, 600);
    expect(items.first.isOverdue, isTrue);
  });

  test('dues due more than 7 days ahead are not listed yet', () {
    final items = DatabaseService.buildActionItems(
      records: [rec('future', DateTime.now().add(const Duration(days: 20)))],
      tenants: [tenant],
      properties: const [],
      units: const [],
    );
    expect(items, isEmpty);
  });

  test('parses both current and legacy status spellings', () {
    expect(RentRecordModel.parseStatus('paid'), RentStatus.paid);
    expect(RentRecordModel.parseStatus('RentStatus.paid'), RentStatus.paid);
    expect(RentRecordModel.parseStatus('partial'), RentStatus.partial);
    expect(RentRecordModel.parseStatus(null), RentStatus.pending);
    expect(RentRecordModel.parseStatus('garbage'), RentStatus.pending);
  });

  group('duplicateMonthlyRentIds', () {
    final due = DateTime(2026, 3, 5);

    test('removes the untouched copy when the same month was already paid', () {
      final ids = DatabaseService.duplicateMonthlyRentIds([
        rec('paidCopy', due, status: RentStatus.paid, paid: 1000),
        rec('ghost', due),
      ]);
      expect(ids, ['ghost']);
    });

    test('keeps exactly one copy when none were paid', () {
      final ids = DatabaseService.duplicateMonthlyRentIds([rec('a', due), rec('b', due), rec('c', due)]);
      expect(ids, ['b', 'c']);
    });

    test('never deletes a record with money against it', () {
      final ids = DatabaseService.duplicateMonthlyRentIds([
        rec('p1', due, status: RentStatus.partial, paid: 200),
        rec('p2', due, status: RentStatus.paid, paid: 1000),
      ]);
      expect(ids, isEmpty);
    });

    test('ignores single records and non-rent titles', () {
      final ids = DatabaseService.duplicateMonthlyRentIds([
        rec('rent', due),
        rec('fee1', due, title: 'Late Fee'),
        rec('fee2', due, title: 'Late Fee'),
      ]);
      expect(ids, isEmpty);
    });
  });

  group('allocateDeposit', () {
    final jan = rec('jan', DateTime(2026, 1, 5));
    final feb = rec('feb', DateTime(2026, 2, 5));
    final mar = rec('mar', DateTime(2026, 3, 5), paid: 300, status: RentStatus.partial);

    test('pays oldest dues first and partially pays the last one', () {
      final a = DatabaseService.allocateDeposit([mar, feb, jan], 1500);
      expect(a, {'jan': 1000, 'feb': 500});
    });

    test('covers everything and leaves the rest of the deposit unused', () {
      final a = DatabaseService.allocateDeposit([jan, mar], 5000);
      expect(a, {'jan': 1000, 'mar': 700});
      expect(a.values.fold<double>(0, (s, v) => s + v), 1700);
    });

    test('zero deposit allocates nothing', () {
      expect(DatabaseService.allocateDeposit([jan], 0), isEmpty);
    });
  });
}
