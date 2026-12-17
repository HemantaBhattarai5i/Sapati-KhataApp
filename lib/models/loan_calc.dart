import 'dart:math' as math;

import '../core/bs_date.dart';
import 'loan.dart';

/// The result of walking a loan's payments up to a chosen date.
class LoanSnapshot {
  const LoanSnapshot({
    required this.asOf,
    required this.principalOutstanding,
    required this.interestCharged,
    required this.interestPaid,
    required this.principalPaid,
    required this.interestDue,
    required this.credit,
    required this.totalDue,
    required this.daysElapsed,
    required this.daysToDue,
    required this.dailyInterest,
    required this.monthlyInterest,
    required this.yearlyInterest,
    required this.status,
    required this.allocations,
  });

  final DateTime asOf;
  final double principalOutstanding;

  /// Total interest charged since the loan began (paid + unpaid).
  final double interestCharged;
  final double interestPaid;
  final double principalPaid;

  /// Interest still unpaid.
  final double interestDue;

  /// Overpayment left after principal and interest were cleared.
  final double credit;
  final double totalDue;
  final int daysElapsed;

  /// Negative when the due date has passed.
  final int? daysToDue;
  final double dailyInterest;
  final double monthlyInterest;
  final double yearlyInterest;
  final LoanStatus status;
  final List<PaymentAllocation> allocations;

  double get totalPaid => interestPaid + principalPaid + credit;
  bool get isOverdue => status == LoanStatus.overdue;
  int get overdueDays =>
      daysToDue == null ? 0 : (daysToDue! < 0 ? -daysToDue! : 0);
}

class PaymentAllocation {
  const PaymentAllocation({
    required this.payment,
    required this.interestPart,
    required this.principalPart,
    required this.creditPart,
  });

  final Payment payment;
  final double interestPart;
  final double principalPart;
  final double creditPart;
}

/// Simple interest, actual days / 365, no compounding.
///
/// A payment first clears interest that has accrued, then reduces the
/// principal. That is the running-account method most village ledgers use,
/// and it keeps the arithmetic explainable to both sides.
LoanSnapshot calculateLoan(
  Loan loan, {
  DateTime? asOf,
  bool? capInterestAtPrincipal,
}) {
  final today = dateOnly(asOf ?? DateTime.now());
  final start = dateOnly(loan.startDate);
  final effectiveAsOf = today.isBefore(start) ? start : today;
  final cap = capInterestAtPrincipal ?? loan.capInterestAtPrincipal;
  final originalPrincipal = loan.principal;

  var principal = loan.principal;
  var interestDue = 0.0;
  var interestCharged = 0.0;
  var interestPaid = 0.0;
  var principalPaid = 0.0;
  var credit = 0.0;
  var lastDate = start;
  final allocations = <PaymentAllocation>[];

  void accrueUntil(DateTime date) {
    final days = date.difference(lastDate).inDays;
    if (days <= 0 || principal <= 0 || loan.annualRate <= 0) {
      lastDate = date;
      return;
    }
    var interest = principal * loan.annualRate / 100 * days / 365;
    if (cap) {
      final room = math.max(0.0, originalPrincipal - interestCharged);
      interest = math.min(interest, room);
    }
    if (interest < 0) interest = 0;
    interestCharged += interest;
    interestDue += interest;
    lastDate = date;
  }

  final payments = [...loan.payments]
    ..sort((a, b) => a.date.compareTo(b.date));

  for (final payment in payments) {
    final paymentDate = dateOnly(payment.date);
    if (paymentDate.isAfter(effectiveAsOf)) continue;
    final applyDate = paymentDate.isBefore(lastDate) ? lastDate : paymentDate;
    accrueUntil(applyDate);

    var remaining = math.max(0.0, payment.amount);
    final interestPart = math.min(remaining, interestDue);
    interestDue -= interestPart;
    interestPaid += interestPart;
    remaining -= interestPart;

    final principalPart = math.min(remaining, principal);
    principal -= principalPart;
    principalPaid += principalPart;
    remaining -= principalPart;

    credit += remaining;
    allocations.add(
      PaymentAllocation(
        payment: payment,
        interestPart: interestPart,
        principalPart: principalPart,
        creditPart: remaining,
      ),
    );
  }

  accrueUntil(effectiveAsOf);

  final totalDue = math.max(0.0, principal + interestDue - credit);
  final dueDate = loan.dueDate == null ? null : dateOnly(loan.dueDate!);
  final daysToDue = dueDate?.difference(effectiveAsOf).inDays;

  LoanStatus status;
  if (loan.settled || totalDue <= 0.5) {
    status = LoanStatus.settled;
  } else if (dueDate != null && effectiveAsOf.isAfter(dueDate)) {
    status = LoanStatus.overdue;
  } else {
    status = LoanStatus.active;
  }

  final daysElapsed = effectiveAsOf.difference(start).inDays;

  return LoanSnapshot(
    asOf: effectiveAsOf,
    principalOutstanding: principal,
    interestCharged: interestCharged,
    interestPaid: interestPaid,
    principalPaid: principalPaid,
    interestDue: interestDue,
    credit: credit,
    totalDue: totalDue,
    daysElapsed: daysElapsed < 0 ? 0 : daysElapsed,
    daysToDue: daysToDue,
    dailyInterest: principal * loan.annualRate / 100 / 365,
    monthlyInterest: principal * loan.annualRate / 100 / 12,
    yearlyInterest: principal * loan.annualRate / 100,
    status: status,
    allocations: allocations,
  );
}

class LedgerSummary {
  const LedgerSummary({
    required this.givenPrincipal,
    required this.takenPrincipal,
    required this.givenDue,
    required this.takenDue,
    required this.interestDue,
    required this.overdueCount,
    required this.activeCount,
    required this.settledCount,
  });

  final double givenPrincipal;
  final double takenPrincipal;
  final double givenDue;
  final double takenDue;
  final double interestDue;
  final int overdueCount;
  final int activeCount;
  final int settledCount;

  double get netReceivable => givenDue - takenDue;
  int get totalCount => activeCount + settledCount;
}

LedgerSummary summarizeLedger(List<Loan> loans, {DateTime? asOf}) {
  var givenPrincipal = 0.0;
  var takenPrincipal = 0.0;
  var givenDue = 0.0;
  var takenDue = 0.0;
  var interestDue = 0.0;
  var overdueCount = 0;
  var activeCount = 0;
  var settledCount = 0;

  for (final loan in loans) {
    final snapshot = calculateLoan(loan, asOf: asOf);
    if (loan.direction == LoanDirection.given) {
      givenPrincipal += snapshot.principalOutstanding;
      givenDue += snapshot.totalDue;
    } else {
      takenPrincipal += snapshot.principalOutstanding;
      takenDue += snapshot.totalDue;
    }
    interestDue += snapshot.interestDue;
    switch (snapshot.status) {
      case LoanStatus.overdue:
        overdueCount++;
        activeCount++;
      case LoanStatus.active:
        activeCount++;
      case LoanStatus.settled:
        settledCount++;
    }
  }

  return LedgerSummary(
    givenPrincipal: givenPrincipal,
    takenPrincipal: takenPrincipal,
    givenDue: givenDue,
    takenDue: takenDue,
    interestDue: interestDue,
    overdueCount: overdueCount,
    activeCount: activeCount,
    settledCount: settledCount,
  );
}

/// Money still receivable / payable for loans started in one BS year.
class YearTotals {
  const YearTotals({
    required this.receivable,
    required this.payable,
    required this.loanCount,
  });

  final double receivable;
  final double payable;
  final int loanCount;

  double get net => receivable - payable;
}

YearTotals totalsForBsYear(List<Loan> loans, int bsYear) {
  var receivable = 0.0;
  var payable = 0.0;
  var count = 0;
  for (final loan in loans) {
    if (BsDate.tryFromDateTime(loan.startDate)?.year != bsYear) continue;
    final snapshot = calculateLoan(loan);
    if (loan.direction == LoanDirection.given) {
      receivable += snapshot.totalDue;
    } else {
      payable += snapshot.totalDue;
    }
    count++;
  }
  return YearTotals(
    receivable: receivable,
    payable: payable,
    loanCount: count,
  );
}
