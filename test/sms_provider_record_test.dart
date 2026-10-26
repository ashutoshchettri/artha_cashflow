import 'package:artha_cashflow/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  test('a known sender is returned without writing to the database',
          () async {
    final first = await db.smsProviderDao.recordProvider(
      senderId: 'NABIL',
      displayName: 'NABIL',
      now: DateTime(2026, 1, 1),
    );

    // Count every write that reaches the database from here on.
    var writes = 0;
    final subscription = db
        .tableUpdates()
        .listen((_) => writes++);
    addTearDown(subscription.cancel);

    final again = await db.smsProviderDao.recordProvider(
      senderId: 'NABIL',
      displayName: 'NABIL',
      now: DateTime(2026, 6, 1),
    );
    await pumpEventQueue();

    expect(again.id, first.id);
    expect(again.updatedAt, first.updatedAt);
    expect(writes, 0);
  });

  test('a renamed sender is still updated', () async {
    final first = await db.smsProviderDao.recordProvider(
      senderId: 'NABIL',
      displayName: 'NABIL',
      now: DateTime(2026, 1, 1),
    );

    final renamed = await db.smsProviderDao.recordProvider(
      senderId: 'NABIL',
      displayName: 'Nabil Bank',
      now: DateTime(2026, 6, 1),
    );

    expect(renamed.id, first.id);
    expect(renamed.displayName, 'Nabil Bank');
  });
}
