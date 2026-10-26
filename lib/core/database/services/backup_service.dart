import 'dart:convert';
import 'package:drift/drift.dart';
import '../app_database.dart';

class BackupService {
  final AppDatabase db;

  BackupService(this.db);

  static const int backupVersion = 1;

  Future<String> exportJson() async {
    final categories = await db.select(db.categories).get();
    final transactions = await db.select(db.transactions).get();
    final financialSources = await db.select(db.financialSources).get();
    final budgets = await db.select(db.budgets).get();
    final loans = await db.select(db.loans).get();
    final loanPayments = await db.select(db.loanPayments).get();
    final settings = await db.select(db.appSettings).get();
    final subscriptions = await db.select(db.subscriptions).get();
    final subscriptionPayments =
        await db.select(db.subscriptionPayments).get();

    final backup = <String, dynamic>{
      'app': 'Artha',
      'backupVersion': backupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': {
        'categories': categories.map((e) => {
          'id': e.id,
          'name': e.name,
          'type': e.type,
          'icon': e.icon,
          'color': e.color,
          'parentId': e.parentId,
          'isDefault': e.isDefault,
          'isActive': e.isActive,
          'createdAt': e.createdAt.toIso8601String(),
          'updatedAt': e.updatedAt.toIso8601String(),
        }).toList(),

        'transactions': transactions.map((e) => {
          'id': e.id,
          'categoryId': e.categoryId,
          'financialSourceId': e.financialSourceId,
          'type': e.type,
          'amountMinor': e.amountMinor,
          'currency': e.currency,
          'merchant': e.merchant,
          'note': e.note,
          'transactionDate': e.transactionDate.toIso8601String(),
          'source': e.source,
          'sourceReference': e.sourceReference,
          'rawMessage': e.rawMessage,
          'isConfirmed': e.isConfirmed,
          'createdAt': e.createdAt.toIso8601String(),
          'updatedAt': e.updatedAt.toIso8601String(),
        }).toList(),

        'financialSources': financialSources.map((e) => {
          'id': e.id,
          'name': e.name,
          'senderId': e.senderId,
          'type': e.type,
          'logoPath': e.logoPath,
          'parserId': e.parserId,
          'isActive': e.isActive,
          'createdAt': e.createdAt.toIso8601String(),
          'updatedAt': e.updatedAt.toIso8601String(),
        }).toList(),

        'budgets': budgets.map((e) => {
          'id': e.id,
          'categoryId': e.categoryId,
          'amountMinor': e.amountMinor,
          'periodType': e.periodType,
          'startDate': e.startDate.toIso8601String(),
          'endDate': e.endDate.toIso8601String(),
          'isActive': e.isActive,
          'createdAt': e.createdAt.toIso8601String(),
          'updatedAt': e.updatedAt.toIso8601String(),
        }).toList(),

        'loans': loans.map((e) => {
          'id': e.id,
          'personName': e.personName,
          'type': e.type,
          'principalMinor': e.principalMinor,
          'currency': e.currency,
          'startDate': e.startDate.toIso8601String(),
          'dueDate': e.dueDate?.toIso8601String(),
          'note': e.note,
          'status': e.status,
          'createdAt': e.createdAt.toIso8601String(),
          'updatedAt': e.updatedAt.toIso8601String(),
        }).toList(),

        'loanPayments': loanPayments.map((e) => {
          'id': e.id,
          'loanId': e.loanId,
          'amountMinor': e.amountMinor,
          'paymentDate': e.paymentDate.toIso8601String(),
          'note': e.note,
          'createdAt': e.createdAt.toIso8601String(),
        }).toList(),

        'appSettings': settings.map((e) => {
          'key': e.key,
          'value': e.value,
          'updatedAt': e.updatedAt.toIso8601String(),
        }).toList(),

        'subscriptions': subscriptions.map((e) => {
          'id': e.id,
          'name': e.name,
          'iconKey': e.iconKey,
          'amountMinor': e.amountMinor,
          'currency': e.currency,
          'billingCycle': e.billingCycle,
          'startDate': e.startDate.toIso8601String(),
          'nextBillingDate': e.nextBillingDate?.toIso8601String(),
          'categoryId': e.categoryId,
          'financialSourceId': e.financialSourceId,
          'note': e.note,
          'status': e.status,
          'createdAt': e.createdAt.toIso8601String(),
          'updatedAt': e.updatedAt.toIso8601String(),
        }).toList(),

        'subscriptionPayments': subscriptionPayments.map((e) => {
          'id': e.id,
          'subscriptionId': e.subscriptionId,
          'transactionId': e.transactionId,
          'amountMinor': e.amountMinor,
          'originalAmountMinor': e.originalAmountMinor,
          'originalCurrency': e.originalCurrency,
          'exchangeRate': e.exchangeRate,
          'periodDate': e.periodDate.toIso8601String(),
          'paymentDate': e.paymentDate.toIso8601String(),
          'createdAt': e.createdAt.toIso8601String(),
        }).toList(),
      },
    };

    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  Map<String, dynamic> validateJson(String jsonString) {
    final decoded = jsonDecode(jsonString);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The backup must be a JSON object.');
    }

    if (decoded['app'] != 'Artha') {
      throw const FormatException('This is not an Artha backup.');
    }

    if (decoded['backupVersion'] != backupVersion) {
      throw const FormatException(
        'Unsupported backup version. Please use a compatible Artha backup.',
      );
    }

    final data = decoded['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException('The backup data section is missing.');
    }

    const requiredTables = [
      'categories',
      'transactions',
      'financialSources',
      'budgets',
      'loans',
      'loanPayments',
      'appSettings',
    ];

    // Added after the first backups were made, so older files lack them.
    const optionalTables = [
      'subscriptions',
      'subscriptionPayments',
    ];

    for (final table in [...requiredTables, ...optionalTables]) {
      if (optionalTables.contains(table) && data[table] == null) continue;

      if (data[table] is! List) {
        throw FormatException('Missing or invalid "$table" data.');
      }

      for (final row in data[table] as List) {
        if (row is! Map<String, dynamic>) {
          throw FormatException('Invalid record in "$table".');
        }
      }
    }

    final categories = _rows(data, 'categories');
    final transactions = _rows(data, 'transactions');
    final sources = _rows(data, 'financialSources');
    final budgets = _rows(data, 'budgets');
    final loans = _rows(data, 'loans');
    final payments = _rows(data, 'loanPayments');
    final settings = _rows(data, 'appSettings');
    final subscriptions = _rows(data, 'subscriptions');
    final subscriptionPayments = _rows(data, 'subscriptionPayments');

    _checkUniqueIds(categories, 'categories');
    _checkUniqueIds(transactions, 'transactions');
    _checkUniqueIds(sources, 'financialSources');
    _checkUniqueIds(budgets, 'budgets');
    _checkUniqueIds(loans, 'loans');
    _checkUniqueIds(payments, 'loanPayments');
    _checkUniqueIds(subscriptions, 'subscriptions');
    _checkUniqueIds(subscriptionPayments, 'subscriptionPayments');

    final categoryIds = categories.map((e) => _int(e, 'id')).toSet();
    final sourceIds = sources.map((e) => _int(e, 'id')).toSet();
    final loanIds = loans.map((e) => _int(e, 'id')).toSet();
    final subscriptionIds = subscriptions.map((e) => _int(e, 'id')).toSet();

    final senderIds = <String>{};

    for (final source in sources) {
      final senderId = _nullableString(source, 'senderId');

      if (senderId == null || senderId.trim().isEmpty) {
        continue;
      }

      if (!senderIds.add(senderId)) {
        throw const FormatException(
          'Duplicate financial source sender IDs were found.',
        );
      }
    }

    for (final category in categories) {
      final parentId = category['parentId'];
      if (parentId != null && !categoryIds.contains(parentId)) {
        throw const FormatException(
          'A category references a missing parent category.',
        );
      }
    }

    for (final transaction in transactions) {
      final categoryId = transaction['categoryId'];
      final sourceId = transaction['financialSourceId'];

      if (categoryId != null && !categoryIds.contains(categoryId)) {
        throw const FormatException(
          'A transaction references a missing category.',
        );
      }

      if (sourceId != null && !sourceIds.contains(sourceId)) {
        throw const FormatException(
          'A transaction references a missing financial source.',
        );
      }
    }

    for (final budget in budgets) {
      if (!categoryIds.contains(_int(budget, 'categoryId'))) {
        throw const FormatException(
          'A budget references a missing category.',
        );
      }
    }

    for (final payment in payments) {
      if (!loanIds.contains(_int(payment, 'loanId'))) {
        throw const FormatException(
          'A loan payment references a missing loan.',
        );
      }
    }

    for (final payment in subscriptionPayments) {
      if (!subscriptionIds.contains(_int(payment, 'subscriptionId'))) {
        throw const FormatException(
          'A subscription payment references a missing subscription.',
        );
      }
    }

    final settingKeys = <String>{};
    for (final setting in settings) {
      if (!settingKeys.add(_string(setting, 'key'))) {
        throw const FormatException(
          'Duplicate app setting keys were found.',
        );
      }
    }

    for (final row in categories) {
      _int(row, 'id');
      _string(row, 'name');
      _string(row, 'type');
      _bool(row, 'isDefault');
      _bool(row, 'isActive');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
      _nullableString(row, 'icon');
      _nullableString(row, 'color');
      _nullableInt(row, 'parentId');
    }

    for (final row in sources) {
      _int(row, 'id');
      _string(row, 'name');
      _nullableString(row, 'senderId');
      _string(row, 'type');
      _nullableString(row, 'logoPath');
      _nullableString(row, 'parserId');
      _bool(row, 'isActive');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
    }

    for (final row in transactions) {
      _int(row, 'id');
      _nullableInt(row, 'categoryId');
      _nullableInt(row, 'financialSourceId');
      _string(row, 'type');
      _int(row, 'amountMinor');
      _string(row, 'currency');
      _nullableString(row, 'merchant');
      _nullableString(row, 'note');
      _date(row, 'transactionDate');
      _string(row, 'source');
      _nullableString(row, 'sourceReference');
      _nullableString(row, 'rawMessage');
      _bool(row, 'isConfirmed');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
    }

    for (final row in budgets) {
      _int(row, 'id');
      _int(row, 'categoryId');
      _int(row, 'amountMinor');
      _string(row, 'periodType');
      _date(row, 'startDate');
      _date(row, 'endDate');
      _bool(row, 'isActive');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
    }

    for (final row in loans) {
      _int(row, 'id');
      _string(row, 'personName');
      _string(row, 'type');
      _int(row, 'principalMinor');
      _string(row, 'currency');
      _date(row, 'startDate');
      _nullableDate(row, 'dueDate');
      _nullableString(row, 'note');
      _string(row, 'status');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
    }

    for (final row in payments) {
      _int(row, 'id');
      _int(row, 'loanId');
      _int(row, 'amountMinor');
      _date(row, 'paymentDate');
      _nullableString(row, 'note');
      _date(row, 'createdAt');
    }

    for (final row in settings) {
      _string(row, 'key');
      _string(row, 'value');
      _date(row, 'updatedAt');
    }

    for (final row in subscriptions) {
      _int(row, 'id');
      _string(row, 'name');
      _nullableString(row, 'iconKey');
      _int(row, 'amountMinor');
      _string(row, 'currency');
      _string(row, 'billingCycle');
      _date(row, 'startDate');
      _nullableDate(row, 'nextBillingDate');
      _nullableInt(row, 'categoryId');
      _nullableInt(row, 'financialSourceId');
      _nullableString(row, 'note');
      _string(row, 'status');
      _date(row, 'createdAt');
      _date(row, 'updatedAt');
    }

    for (final row in subscriptionPayments) {
      _int(row, 'id');
      _int(row, 'subscriptionId');
      _nullableInt(row, 'transactionId');
      _int(row, 'amountMinor');
      _nullableInt(row, 'originalAmountMinor');
      _nullableString(row, 'originalCurrency');
      _nullableDouble(row, 'exchangeRate');
      _date(row, 'periodDate');
      _date(row, 'paymentDate');
      _date(row, 'createdAt');
    }

    return decoded;
  }

  Future<void> restoreJson(String jsonString) async {
    final backup = validateJson(jsonString);
    final data = backup['data'] as Map<String, dynamic>;

    final categories = _rows(data, 'categories');
    final sources = _rows(data, 'financialSources');
    final transactions = _rows(data, 'transactions');
    final budgets = _rows(data, 'budgets');
    final loans = _rows(data, 'loans');
    final payments = _rows(data, 'loanPayments');
    final settings = _rows(data, 'appSettings');
    final subscriptions = _rows(data, 'subscriptions');
    final subscriptionPayments = _rows(data, 'subscriptionPayments');

    await db.transaction(() async {
      await db.delete(db.subscriptionPayments).go();
      await db.delete(db.subscriptions).go();
      await db.delete(db.loanPayments).go();
      await db.delete(db.transactions).go();
      await db.delete(db.budgets).go();
      await db.delete(db.loans).go();
      await db.delete(db.financialSources).go();
      await db.delete(db.categories).go();
      await db.delete(db.appSettings).go();

      for (final e in categories) {
        await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: Value(_int(e, 'id')),
            name: _string(e, 'name'),
            type: _string(e, 'type'),
            icon: Value(_nullableString(e, 'icon')),
            color: Value(_nullableString(e, 'color')),
            parentId: Value(_nullableInt(e, 'parentId')),
            isDefault: Value(_bool(e, 'isDefault')),
            isActive: Value(_bool(e, 'isActive')),
            createdAt: _date(e, 'createdAt'),
            updatedAt: _date(e, 'updatedAt'),
          ),
        );
      }

      for (final e in sources) {
        await db.into(db.financialSources).insert(
          FinancialSourcesCompanion.insert(
            id: Value(_int(e, 'id')),
            name: _string(e, 'name'),
            senderId: Value(_nullableString(e, 'senderId')),
            type: _string(e, 'type'),
            logoPath: Value(_nullableString(e, 'logoPath')),
            parserId: Value(_nullableString(e, 'parserId')),
            isActive: Value(_bool(e, 'isActive')),
            createdAt: _date(e, 'createdAt'),
            updatedAt: _date(e, 'updatedAt'),
          ),
        );
      }

      for (final e in transactions) {
        await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: Value(_int(e, 'id')),
            categoryId: Value(_nullableInt(e, 'categoryId')),
            financialSourceId: Value(_nullableInt(e, 'financialSourceId')),
            type: _string(e, 'type'),
            amountMinor: _int(e, 'amountMinor'),
            currency: Value(_string(e, 'currency')),
            merchant: Value(_nullableString(e, 'merchant')),
            note: Value(_nullableString(e, 'note')),
            transactionDate: _date(e, 'transactionDate'),
            source: Value(_string(e, 'source')),
            sourceReference: Value(_nullableString(e, 'sourceReference')),
            rawMessage: Value(_nullableString(e, 'rawMessage')),
            isConfirmed: Value(_bool(e, 'isConfirmed')),
            createdAt: _date(e, 'createdAt'),
            updatedAt: _date(e, 'updatedAt'),
          ),
        );
      }

      for (final e in budgets) {
        await db.into(db.budgets).insert(
          BudgetsCompanion.insert(
            id: Value(_int(e, 'id')),
            categoryId: _int(e, 'categoryId'),
            amountMinor: _int(e, 'amountMinor'),
            periodType: _string(e, 'periodType'),
            startDate: _date(e, 'startDate'),
            endDate: _date(e, 'endDate'),
            isActive: Value(_bool(e, 'isActive')),
            createdAt: _date(e, 'createdAt'),
            updatedAt: _date(e, 'updatedAt'),
          ),
        );
      }

      for (final e in loans) {
        await db.into(db.loans).insert(
          LoansCompanion.insert(
            id: Value(_int(e, 'id')),
            personName: _string(e, 'personName'),
            type: _string(e, 'type'),
            principalMinor: _int(e, 'principalMinor'),
            currency: Value(_string(e, 'currency')),
            startDate: _date(e, 'startDate'),
            dueDate: Value(_nullableDate(e, 'dueDate')),
            note: Value(_nullableString(e, 'note')),
            status: Value(_string(e, 'status')),
            createdAt: _date(e, 'createdAt'),
            updatedAt: _date(e, 'updatedAt'),
          ),
        );
      }

      for (final e in payments) {
        await db.into(db.loanPayments).insert(
          LoanPaymentsCompanion.insert(
            id: Value(_int(e, 'id')),
            loanId: _int(e, 'loanId'),
            amountMinor: _int(e, 'amountMinor'),
            paymentDate: _date(e, 'paymentDate'),
            note: Value(_nullableString(e, 'note')),
            createdAt: _date(e, 'createdAt'),
          ),
        );
      }

      for (final e in settings) {
        await db.into(db.appSettings).insert(
          AppSettingsCompanion.insert(
            key: _string(e, 'key'),
            value: _string(e, 'value'),
            updatedAt: _date(e, 'updatedAt'),
          ),
        );
      }

      for (final e in subscriptions) {
        await db.into(db.subscriptions).insert(
          SubscriptionsCompanion.insert(
            id: Value(_int(e, 'id')),
            name: _string(e, 'name'),
            iconKey: Value(_nullableString(e, 'iconKey')),
            amountMinor: _int(e, 'amountMinor'),
            currency: Value(_string(e, 'currency')),
            billingCycle: Value(_string(e, 'billingCycle')),
            startDate: _date(e, 'startDate'),
            nextBillingDate: Value(_nullableDate(e, 'nextBillingDate')),
            categoryId: Value(_nullableInt(e, 'categoryId')),
            financialSourceId: Value(_nullableInt(e, 'financialSourceId')),
            note: Value(_nullableString(e, 'note')),
            status: Value(_string(e, 'status')),
            createdAt: _date(e, 'createdAt'),
            updatedAt: _date(e, 'updatedAt'),
          ),
        );
      }

      for (final e in subscriptionPayments) {
        await db.into(db.subscriptionPayments).insert(
          SubscriptionPaymentsCompanion.insert(
            id: Value(_int(e, 'id')),
            subscriptionId: _int(e, 'subscriptionId'),
            transactionId: Value(_nullableInt(e, 'transactionId')),
            amountMinor: _int(e, 'amountMinor'),
            originalAmountMinor: Value(_nullableInt(e, 'originalAmountMinor')),
            originalCurrency: Value(_nullableString(e, 'originalCurrency')),
            exchangeRate: Value(_nullableDouble(e, 'exchangeRate')),
            periodDate: _date(e, 'periodDate'),
            paymentDate: _date(e, 'paymentDate'),
            createdAt: _date(e, 'createdAt'),
          ),
        );
      }
    });
  }

  /// Rows of [key]; an absent optional table reads as empty.
  static List<Map<String, dynamic>> _rows(
      Map<String, dynamic> data,
      String key,
      ) {
    return ((data[key] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
  }

  static int _int(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! int) {
      throw FormatException('"$key" must be an integer.');
    }
    return value;
  }

  static int? _nullableInt(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is! int) {
      throw FormatException('"$key" must be an integer or null.');
    }
    return value;
  }

  static double? _nullableDouble(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return null;
    if (value is! num) {
      throw FormatException('"$key" must be a number or null.');
    }
    return value.toDouble();
  }

  static String _string(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! String) {
      throw FormatException('"$key" must be a string.');
    }
    return value;
  }

  static String? _nullableString(
      Map<String, dynamic> row,
      String key,
      ) {
    final value = row[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('"$key" must be a string or null.');
    }
    return value;
  }

  static bool _bool(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! bool) {
      throw FormatException('"$key" must be a boolean.');
    }
    return value;
  }

  static DateTime _date(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! String) {
      throw FormatException('"$key" must be an ISO date string.');
    }

    final date = DateTime.tryParse(value);
    if (date == null) {
      throw FormatException('"$key" contains an invalid date.');
    }
    return date;
  }

  static DateTime? _nullableDate(
      Map<String, dynamic> row,
      String key,
      ) {
    if (row[key] == null) return null;
    return _date(row, key);
  }

  static void _checkUniqueIds(
      List<Map<String, dynamic>> rows,
      String table,
      ) {
    final ids = <int>{};

    for (final row in rows) {
      final id = _int(row, 'id');
      if (!ids.add(id)) {
        throw FormatException('Duplicate IDs were found in "$table".');
      }
    }
  }
}
