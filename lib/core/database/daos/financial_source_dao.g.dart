// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'financial_source_dao.dart';

// ignore_for_file: type=lint
mixin _$FinancialSourceDaoMixin on DatabaseAccessor<AppDatabase> {
  $FinancialSourcesTable get financialSources =>
      attachedDatabase.financialSources;
  FinancialSourceDaoManager get managers => FinancialSourceDaoManager(this);
}

class FinancialSourceDaoManager {
  final _$FinancialSourceDaoMixin _db;
  FinancialSourceDaoManager(this._db);
  $$FinancialSourcesTableTableManager get financialSources =>
      $$FinancialSourcesTableTableManager(
        _db.attachedDatabase,
        _db.financialSources,
      );
}
