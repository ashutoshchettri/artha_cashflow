import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/loan_payments_table.dart';
import '../tables/loans_table.dart';

part 'loan_dao.g.dart';

@DriftAccessor(
  tables: [
    Loans,
    LoanPayments,
  ],
)
class LoanDao extends DatabaseAccessor<AppDatabase>
    with _$LoanDaoMixin {
  LoanDao(super.db);

  Future<List<Loan>> getAllLoans() {
    return (select(loans)
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.startDate),
      ]))
        .get();
  }

  Future<List<Loan>> getActiveLoans() {
    return (select(loans)
      ..where((tbl) => tbl.status.equals('active'))
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.startDate),
      ]))
        .get();
  }

  Future<List<Loan>> getLoansByType(String type) {
    return (select(loans)
      ..where(
            (tbl) =>
        tbl.type.equals(type) &
        tbl.status.equals('active'),
      )
      ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.startDate),
      ]))
        .get();
  }

  Future<Loan?> getLoanById(int id) {
    return (select(loans)
      ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> insertLoan(
      LoansCompanion loan,
      ) {
    return into(loans).insert(loan);
  }

  Future<bool> updateLoan(
      LoansCompanion loan,
      ) {
    return update(loans).replace(loan);
  }

  Future<void> markLoanAsPaid(int id) {
    return (update(loans)
      ..where((tbl) => tbl.id.equals(id)))
        .write(
      const LoansCompanion(
        status: Value('paid'),
      ),
    );
  }

  Future<void> cancelLoan(int id) {
    return (update(loans)
      ..where((tbl) => tbl.id.equals(id)))
        .write(
      const LoansCompanion(
        status: Value('cancelled'),
      ),
    );
  }

  Future<int> deleteLoan(int id) {
    return (delete(loans)
      ..where((tbl) => tbl.id.equals(id)))
        .go();
  }

  Future<int> getTotalPaid(int loanId) async {
    final query = selectOnly(loanPayments)
      ..addColumns([
        loanPayments.amountMinor.sum(),
      ])
      ..where(
        loanPayments.loanId.equals(loanId),
      );

    final result = await query.getSingle();

    return result.read(loanPayments.amountMinor.sum()) ?? 0;
  }

  Future<int> getRemainingAmount(int loanId) async {
    final loan = await getLoanById(loanId);

    if (loan == null) {
      return 0;
    }

    final totalPaid = await getTotalPaid(loanId);

    final remaining = loan.principalMinor - totalPaid;

    return remaining > 0 ? remaining : 0;
  }
}