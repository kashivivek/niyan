import 'package:intl/intl.dart';

enum RentFrequency { weekly, fortnightly, monthly, quarterly, yearly }

extension RentFrequencyX on RentFrequency {
  String get label => switch (this) {
        RentFrequency.weekly => 'Weekly',
        RentFrequency.fortnightly => 'Fortnightly',
        RentFrequency.monthly => 'Monthly',
        RentFrequency.quarterly => 'Quarterly',
        RentFrequency.yearly => 'Yearly',
      };

  /// Suffix for amounts, e.g. "/week".
  String get perLabel => switch (this) {
        RentFrequency.weekly => '/week',
        RentFrequency.fortnightly => '/fortnight',
        RentFrequency.monthly => '/month',
        RentFrequency.quarterly => '/quarter',
        RentFrequency.yearly => '/year',
      };

  /// Title stored on generated rent records ("Monthly Rent" kept for legacy data).
  String get recordTitle => '$label Rent';

  bool get isDayBased =>
      this == RentFrequency.weekly || this == RentFrequency.fortnightly;

  /// Approximate number of payments per year, for annualised figures.
  double get periodsPerYear => switch (this) {
        RentFrequency.weekly => 52,
        RentFrequency.fortnightly => 26,
        RentFrequency.monthly => 12,
        RentFrequency.quarterly => 4,
        RentFrequency.yearly => 1,
      };

  static RentFrequency parse(Object? raw) => RentFrequency.values.firstWhere(
        (f) => f.name == raw?.toString().split('.').last,
        orElse: () => RentFrequency.monthly,
      );
}

/// Pure date logic for recurring rent; no Firestore access, so it is unit-testable.
class RentSchedule {
  RentSchedule._();

  static const recurringTitles = {
    'Monthly Rent',
    'Weekly Rent',
    'Fortnightly Rent',
    'Quarterly Rent',
    'Yearly Rent',
  };

  static bool isRecurringRentTitle(String title) => recurringTitles.contains(title);

  /// Where rent is customarily weekly, suggest that; everywhere else monthly.
  static RentFrequency defaultForRegion(String? region) =>
      const {'AU', 'NZ'}.contains(region) ? RentFrequency.weekly : RentFrequency.monthly;

  /// Unique key of the rent period a due date belongs to.
  static String periodKey(RentFrequency frequency, DateTime due) =>
      DateFormat(frequency.isDayBased ? 'yyyy-MM-dd' : 'yyyy-MM').format(due);

  static DateTime _clampedDay(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final d = day > lastDay ? lastDay : (day < 1 ? 1 : day);
    return DateTime(year, month, d);
  }

  // UTC so a daylight-saving shift (23h/25h day) doesn't change the day count.
  static int daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day)
          .difference(DateTime.utc(a.year, a.month, a.day))
          .inDays;

  /// Due dates in [from, until] (inclusive, by day) for a tenancy anchored at [anchor].
  static List<DateTime> dueDates({
    required RentFrequency frequency,
    required DateTime anchor,
    required int dueDay,
    required DateTime from,
    required DateTime until,
  }) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(until.year, until.month, until.day);
    final a = DateTime(anchor.year, anchor.month, anchor.day);
    final result = <DateTime>[];

    if (frequency.isDayBased) {
      final step = frequency == RentFrequency.weekly ? 7 : 14;
      var d = a;
      if (d.isBefore(start)) {
        final periods = (daysBetween(d, start) / step).ceil();
        d = DateTime(a.year, a.month, a.day + periods * step);
      }
      while (!d.isAfter(end)) {
        result.add(d);
        d = DateTime(d.year, d.month, d.day + step);
      }
      return result;
    }

    final stepMonths = switch (frequency) {
      RentFrequency.quarterly => 3,
      RentFrequency.yearly => 12,
      _ => 1,
    };
    var monthIndex = a.year * 12 + (a.month - 1);
    final startIndex = start.year * 12 + (start.month - 1);
    if (monthIndex < startIndex) {
      final skip = ((startIndex - monthIndex) / stepMonths).floor() * stepMonths;
      monthIndex += skip;
    }
    while (true) {
      final d = _clampedDay(monthIndex ~/ 12, monthIndex % 12 + 1, dueDay);
      if (d.isAfter(end)) break;
      if (!d.isBefore(start)) result.add(d);
      monthIndex += stepMonths;
    }
    return result;
  }

  /// Adds whole months, clamping to the end of shorter months.
  static DateTime addMonths(DateTime date, int months) {
    final index = date.year * 12 + (date.month - 1) + months;
    return _clampedDay(index ~/ 12, index % 12 + 1, date.day);
  }

  /// Latest date on or before [now] that is [start] + k * [intervalMonths] (k >= 1).
  static DateTime? lastAnniversary(DateTime start, int intervalMonths, DateTime now) {
    if (intervalMonths <= 0) return null;
    DateTime? last;
    var k = 1;
    var d = addMonths(start, intervalMonths);
    while (!d.isAfter(now)) {
      last = d;
      k++;
      d = addMonths(start, intervalMonths * k);
    }
    return last;
  }

  /// Next date strictly after [now] that is [start] + k * [intervalMonths] (k >= 1).
  static DateTime? nextAnniversary(DateTime start, int intervalMonths, DateTime now) {
    if (intervalMonths <= 0) return null;
    var k = 1;
    var d = addMonths(start, intervalMonths);
    while (!d.isAfter(now)) {
      k++;
      d = addMonths(start, intervalMonths * k);
    }
    return d;
  }
}
