import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/loan_payments_table.dart';

part 'loan_payment_dao.g.dart';

@DriftAccessor(tables: [LoanPayments])
class LoanPaymentDao extends DatabaseAccessor<AppDatabase>
    with _$LoanPaymentDaoMixin {
  LoanPaymentDao(super.db);

  Future<List<LoanPayment>> getPaymentsForLoan(int loanId) {
    return (select(loanPayments)
      ..where((tbl) => tbl.loanId.equals(loanId))
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.paymentDate),
      ]))
        .get();
  }

  Future<LoanPayment?> getPaymentById(int id) {
    return (select(loanPayments)
      ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertPayment(
      LoanPaymentsCompanion payment,
      ) {
    return into(loanPayments).insert(payment);
  }

  Future<bool> updatePayment(
      LoanPaymentsCompanion payment,
      ) {
    return update(loanPayments).replace(payment);
  }

  Future<int> deletePayment(int id) {
    return (delete(loanPayments)
      ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Future<int> deletePaymentsForLoan(int loanId) {
    return (delete(loanPayments)
      ..where((tbl) => tbl.loanId.equals(loanId)))
        .go();
  }
}