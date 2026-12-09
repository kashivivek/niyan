import 'package:myapp/models/transaction_model.dart';

/// Transaction categories. Deposit categories are kept out of profit & loss,
/// since a security deposit is held for the tenant rather than earned.
class TxCategory {
  TxCategory._();

  static const rent = 'rent';
  static const lateFee = 'late_fee';
  static const otherIncome = 'other_income';
  static const depositReceived = 'deposit_received';

  static const repairs = 'repairs';
  static const maintenance = 'maintenance';
  static const utilities = 'utilities';
  static const propertyTax = 'property_tax';
  static const insurance = 'insurance';
  static const loanInterest = 'loan_interest';
  static const management = 'management';
  static const cleaning = 'cleaning';
  static const legal = 'legal';
  static const otherExpense = 'other_expense';
  static const depositRefund = 'deposit_refund';

  static const incomeCategories = [rent, lateFee, otherIncome, depositReceived];
  static const expenseCategories = [
    repairs, maintenance, utilities, propertyTax, insurance, loanInterest,
    management, cleaning, legal, otherExpense, depositRefund,
  ];

  static const _labels = {
    rent: 'Rent',
    lateFee: 'Late Fee',
    otherIncome: 'Other Income',
    depositReceived: 'Security Deposit Received',
    repairs: 'Repairs',
    maintenance: 'Maintenance',
    utilities: 'Utilities',
    propertyTax: 'Property Tax',
    insurance: 'Insurance',
    loanInterest: 'Loan / Mortgage Interest',
    management: 'Management Fees',
    cleaning: 'Cleaning',
    legal: 'Legal & Professional',
    otherExpense: 'Other Expense',
    depositRefund: 'Security Deposit Refund',
  };

  static String label(String category) => _labels[category] ?? category;

  static bool isDeposit(String category) =>
      category == depositReceived || category == depositRefund;

  static List<String> forType(TransactionType type) =>
      type == TransactionType.income ? incomeCategories : expenseCategories;

  /// Category for transactions saved before categories existed.
  static String infer(TransactionModel tx) {
    final d = tx.description.toLowerCase();
    if (tx.type == TransactionType.income) {
      if (d.contains('late fee')) return lateFee;
      if (d.contains('rent') || d.contains('payment for') || tx.month != null) return rent;
      return otherIncome;
    }
    if (d.contains('repair')) return repairs;
    if (d.contains('maintenance')) return maintenance;
    return otherExpense;
  }
}
