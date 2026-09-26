// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'loan_payment_dao.dart';

// ignore_for_file: type=lint
mixin _$LoanPaymentDaoMixin on DatabaseAccessor<AppDatabase> {
  $LoanPaymentsTable get loanPayments => attachedDatabase.loanPayments;
  LoanPaymentDaoManager get managers => LoanPaymentDaoManager(this);
}

class LoanPaymentDaoManager {
  final _$LoanPaymentDaoMixin _db;
  LoanPaymentDaoManager(this._db);
  $$LoanPaymentsTableTableManager get loanPayments =>
      $$LoanPaymentsTableTableManager(_db.attachedDatabase, _db.loanPayments);
}
