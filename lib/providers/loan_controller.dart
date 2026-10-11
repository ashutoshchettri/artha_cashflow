import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';
import 'loan_provider.dart';

final loanControllerProvider =
Provider<LoanController>((ref) {
  return LoanController(ref);
});

class LoanController {
  final Ref ref;

  LoanController(this.ref);

  Future<int> addLoan(
      LoansCompanion loan,
      ) async {
    final dao = ref.read(loanDaoProvider);

    final id = await dao.insertLoan(loan);

    _invalidateLoans();

    return id;
  }

  Future<void> updateLoan(
      LoansCompanion loan,
      ) async {
    final dao = ref.read(loanDaoProvider);

    await dao.updateLoan(loan);

    _invalidateLoans();
  }

  Future<void> markLoanAsPaid(int id) async {
    final dao = ref.read(loanDaoProvider);

    await dao.markLoanAsPaid(id);

    _invalidateLoans();
    _invalidateLoanDetails(id);
  }

  Future<void> cancelLoan(int id) async {
    final dao = ref.read(loanDaoProvider);

    await dao.cancelLoan(id);

    _invalidateLoans();
    _invalidateLoanDetails(id);
  }

  Future<void> deleteLoan(int id) async {
    final dao = ref.read(loanDaoProvider);
    final paymentDao = ref.read(loanPaymentDaoProvider);

    await paymentDao.deletePaymentsForLoan(id);
    await dao.deleteLoan(id);

    _invalidateLoans();
    _invalidateLoanDetails(id);
  }

  Future<int> addPayment(
      LoanPaymentsCompanion payment,
      ) async {
    final dao = ref.read(loanPaymentDaoProvider);

    final id = await dao.insertPayment(payment);

    final loanId = payment.loanId.value;

    _invalidateLoanDetails(loanId);

    return id;
  }

  Future<void> updatePayment(
      LoanPaymentsCompanion payment,
      ) async {
    final dao = ref.read(loanPaymentDaoProvider);

    final existingPayment = await dao.getPaymentById(
      payment.id.value,
    );

    await dao.updatePayment(payment);

    if (existingPayment != null) {
      _invalidateLoanDetails(existingPayment.loanId);
    }

    _invalidateLoanDetails(payment.loanId.value);
  }

  Future<void> deletePayment(
      int paymentId,
      int loanId,
      ) async {
    final dao = ref.read(loanPaymentDaoProvider);

    await dao.deletePayment(paymentId);

    _invalidateLoanDetails(loanId);
  }

  void _invalidateLoans() {
    ref.invalidate(loanOverviewProvider);
    ref.invalidate(allLoansProvider);
    ref.invalidate(activeLoansProvider);
    ref.invalidate(lentLoansProvider);
    ref.invalidate(borrowedLoansProvider);
  }

  void _invalidateLoanDetails(int loanId) {
    ref.invalidate(loanByIdProvider(loanId));
    ref.invalidate(loanPaymentsProvider(loanId));
    ref.invalidate(loanTotalPaidProvider(loanId));
    ref.invalidate(loanRemainingAmountProvider(loanId));
  }
}