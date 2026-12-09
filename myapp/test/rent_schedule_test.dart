import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/utils/rent_schedule.dart';

void main() {
  group('RentSchedule.dueDates', () {
    test('monthly clamps the due day to short months', () {
      final d = RentSchedule.dueDates(
        frequency: RentFrequency.monthly,
        anchor: DateTime(2026, 1, 1),
        dueDay: 31,
        from: DateTime(2026, 1, 1),
        until: DateTime(2026, 3, 31),
      );
      expect(d, [DateTime(2026, 1, 31), DateTime(2026, 2, 28), DateTime(2026, 3, 31)]);
    });

    test('weekly steps 7 days from the anchor and starts at the first due on/after from', () {
      final d = RentSchedule.dueDates(
        frequency: RentFrequency.weekly,
        anchor: DateTime(2026, 3, 2),
        dueDay: 1,
        from: DateTime(2026, 3, 10),
        until: DateTime(2026, 3, 31),
      );
      expect(d, [DateTime(2026, 3, 16), DateTime(2026, 3, 23), DateTime(2026, 3, 30)]);
    });

    test('fortnightly crosses month boundaries correctly', () {
      final d = RentSchedule.dueDates(
        frequency: RentFrequency.fortnightly,
        anchor: DateTime(2026, 1, 20),
        dueDay: 1,
        from: DateTime(2026, 1, 1),
        until: DateTime(2026, 2, 28),
      );
      expect(d, [DateTime(2026, 1, 20), DateTime(2026, 2, 3), DateTime(2026, 2, 17)]);
    });

    test('quarterly stays aligned to the anchor month', () {
      final d = RentSchedule.dueDates(
        frequency: RentFrequency.quarterly,
        anchor: DateTime(2025, 11, 5),
        dueDay: 5,
        from: DateTime(2026, 1, 1),
        until: DateTime(2026, 12, 31),
      );
      expect(d, [DateTime(2026, 2, 5), DateTime(2026, 5, 5), DateTime(2026, 8, 5), DateTime(2026, 11, 5)]);
    });

    test('yearly returns one due per year', () {
      final d = RentSchedule.dueDates(
        frequency: RentFrequency.yearly,
        anchor: DateTime(2024, 6, 15),
        dueDay: 15,
        from: DateTime(2025, 1, 1),
        until: DateTime(2026, 12, 31),
      );
      expect(d, [DateTime(2025, 6, 15), DateTime(2026, 6, 15)]);
    });
  });

  test('period keys: month for monthly, day for weekly', () {
    final due = DateTime(2026, 3, 9);
    expect(RentSchedule.periodKey(RentFrequency.monthly, due), '2026-03');
    expect(RentSchedule.periodKey(RentFrequency.weekly, due), '2026-03-09');
  });

  test('region defaults', () {
    expect(RentSchedule.defaultForRegion('AU'), RentFrequency.weekly);
    expect(RentSchedule.defaultForRegion('IN'), RentFrequency.monthly);
    expect(RentSchedule.defaultForRegion(null), RentFrequency.monthly);
  });

  test('lastAnniversary returns the latest anniversary on or before now', () {
    final start = DateTime(2024, 3, 10);
    expect(RentSchedule.lastAnniversary(start, 12, DateTime(2025, 3, 9)), isNull);
    expect(RentSchedule.lastAnniversary(start, 12, DateTime(2025, 3, 10)), DateTime(2025, 3, 10));
    expect(RentSchedule.lastAnniversary(start, 12, DateTime(2026, 9, 1)), DateTime(2026, 3, 10));
  });

  test('nextAnniversary returns the next renewal strictly after now', () {
    final start = DateTime(2025, 1, 31);
    expect(RentSchedule.nextAnniversary(start, 11, DateTime(2025, 6, 1)), DateTime(2025, 12, 31));
    expect(RentSchedule.nextAnniversary(start, 12, DateTime(2026, 1, 31)), DateTime(2027, 1, 31));
    expect(RentSchedule.nextAnniversary(start, 0, DateTime(2026, 1, 1)), isNull);
  });
}
