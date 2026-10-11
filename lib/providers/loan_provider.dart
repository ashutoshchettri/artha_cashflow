import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import 'dao_providers.dart';

final allLoansProvider =
FutureProvider<List<Loan>>((ref) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getAllLoans();
});

final activeLoansProvider =
FutureProvider<List<Loan>>((ref) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getActiveLoans();
});

final lentLoansProvider =
FutureProvider<List<Loan>>((ref) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getLoansByType('lent');
});

final borrowedLoansProvider =
FutureProvider<List<Loan>>((ref) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getLoansByType('borrowed');
});

final loanByIdProvider =
FutureProvider.family<Loan?, int>((ref, loanId) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getLoanById(loanId);
});

final loanPaymentsProvider =
FutureProvider.family<List<LoanPayment>, int>(
      (ref, loanId) {
    final dao = ref.watch(loanPaymentDaoProvider);

    return dao.getPaymentsForLoan(loanId);
  },
);

final loanTotalPaidProvider =
FutureProvider.family<int, int>((ref, loanId) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getTotalPaid(loanId);
});

final loanRemainingAmountProvider =
FutureProvider.family<int, int>((ref, loanId) {
  final dao = ref.watch(loanDaoProvider);

  return dao.getRemainingAmount(loanId);
});

final loanOverviewProvider = FutureProvider<Map<String, int>>((ref) async {
  final dao = ref.watch(loanDaoProvider);
  final loans = await dao.getActiveLoans();

  var lent = 0;
  var borrowed = 0;

  for (final loan in loans) {
    final remaining = await dao.getRemainingAmount(loan.id);

    if (loan.type == 'lent') {
      lent += remaining;
    } else if (loan.type == 'borrowed') {
      borrowed += remaining;
    }
  }

  return {
    'lent': lent,
    'borrowed': borrowed,
  };
});