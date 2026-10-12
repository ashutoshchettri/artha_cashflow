// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sms_provider_dao.dart';

// ignore_for_file: type=lint
mixin _$SmsProviderDaoMixin on DatabaseAccessor<AppDatabase> {
  $FinancialSourcesTable get financialSources =>
      attachedDatabase.financialSources;
  $SmsProvidersTable get smsProviders => attachedDatabase.smsProviders;
  SmsProviderDaoManager get managers => SmsProviderDaoManager(this);
}

class SmsProviderDaoManager {
  final _$SmsProviderDaoMixin _db;
  SmsProviderDaoManager(this._db);
  $$FinancialSourcesTableTableManager get financialSources =>
      $$FinancialSourcesTableTableManager(
        _db.attachedDatabase,
        _db.financialSources,
      );
  $$SmsProvidersTableTableManager get smsProviders =>
      $$SmsProvidersTableTableManager(_db.attachedDatabase, _db.smsProviders);
}
