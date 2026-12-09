/// Outcome of moving a tenant out of a unit, shown to the landlord.
class MoveOutSummary {
  final double totalDue;
  final double depositApplied;
  final double remainingDue;
  final double depositRefundDue;

  const MoveOutSummary({
    required this.totalDue,
    required this.depositApplied,
    required this.remainingDue,
    required this.depositRefundDue,
  });

  static const empty = MoveOutSummary(
    totalDue: 0,
    depositApplied: 0,
    remainingDue: 0,
    depositRefundDue: 0,
  );
}
