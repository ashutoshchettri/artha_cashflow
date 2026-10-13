import 'dart:io';

import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';
import 'notification_access.dart';
import 'wallet_catalog.dart';
import 'wallet_notification_parser.dart';

/// Outcome of draining the pending wallet notifications.
class WalletNotificationSyncResult {
  final int imported;
  final int skipped;
  final int transfers;

  /// Bodies of notifications that were read but could not be recognized as a
  /// transaction (no amount, or ambiguous debit/credit wording). Shown to the
  /// user so an unimported notification never fails silently.
  final List<String> unrecognized;

  const WalletNotificationSyncResult({
    required this.imported,
    required this.skipped,
    required this.transfers,
    this.unrecognized = const [],
  });

  static const empty = WalletNotificationSyncResult(
    imported: 0,
    skipped: 0,
    transfers: 0,
  );
}

/// Per-notification processing outcome.
class _Outcome {
  final bool inserted;
  final bool transfer;

  /// The notification body when it was read but not recognized as a
  /// transaction; `null` otherwise.
  final String? unrecognized;

  const _Outcome({
    required this.inserted,
    required this.transfer,
    this.unrecognized,
  });

  static const skipped = _Outcome(inserted: false, transfer: false);

  static _Outcome notRecognized(String body) =>
      _Outcome(inserted: false, transfer: false, unrecognized: body);
}

/// Reads queued wallet notifications and records them as transactions.
///
/// The heavy lifting (parsing, de-duplication, transfer matching) happens here
/// in Dart so it can reuse the Drift database and mirror the SMS import path.
class WalletNotificationService {
  WalletNotificationService._();

  static final WalletNotificationService instance =
      WalletNotificationService._();

  /// How far apart the two legs of a bank-to-wallet transfer may be.
  static const Duration transferWindow = Duration(hours: 3);

  /// Drains and processes the native notification queue.
  ///
  /// Pass [database] to reuse an existing connection (e.g. in tests); otherwise
  /// a short-lived connection is opened and closed.
  Future<WalletNotificationSyncResult> syncPending({
    AppDatabase? database,
  }) async {
    if (!Platform.isAndroid) return WalletNotificationSyncResult.empty;

    final pending = await NotificationAccess.drainPending();

    return record(pending, database: database);
  }

  /// Parses and stores [pending] notifications.
  ///
  /// Separated from [syncPending] so the pipeline can be exercised without the
  /// Android platform channel. Pass [database] to reuse an existing connection
  /// (e.g. in tests); otherwise a short-lived connection is opened and closed.
  Future<WalletNotificationSyncResult> record(
    List<WalletNotificationPayload> pending, {
    AppDatabase? database,
  }) async {
    if (pending.isEmpty) return WalletNotificationSyncResult.empty;

    final db = database ?? AppDatabase();

    try {
      var imported = 0;
      var skipped = 0;
      var transfers = 0;
      final unrecognized = <String>[];

      for (final payload in pending) {
        try {
          final outcome = await _process(db, payload);

          if (outcome.inserted) {
            imported++;
          } else {
            skipped++;
          }

          if (outcome.transfer) transfers++;

          final body = outcome.unrecognized;
          if (body != null && unrecognized.length < 3) {
            unrecognized.add(body);
          }
        } catch (_) {
          // A single malformed notification must not abort the whole drain.
          skipped++;
        }
      }

      return WalletNotificationSyncResult(
        imported: imported,
        skipped: skipped,
        transfers: transfers,
        unrecognized: unrecognized,
      );
    } finally {
      if (database == null) {
        await db.close();
      }
    }
  }

  /// Records one notification.
  Future<_Outcome> _process(
    AppDatabase db,
    WalletNotificationPayload payload,
  ) async {
    final parsed = WalletNotificationParser.parse(
      packageName: payload.packageName,
      title: payload.title,
      text: payload.text,
      bigText: payload.bigText,
      postedAt: payload.postedAt,
    );

    if (parsed == null) {
      return _Outcome.notRecognized(
        WalletNotificationParser.composeBody(
          title: payload.title,
          text: payload.text,
          bigText: payload.bigText,
        ),
      );
    }

    final source = await _sourceFor(db, payload, parsed);

    final now = DateTime.now();

    final companion = TransactionsCompanion.insert(
      type: parsed.type,
      amountMinor: parsed.amountMinor,
      transactionDate: parsed.transactionDate,
      financialSourceId: Value(source.id),
      merchant: Value(parsed.merchant),
      source: const Value('notification'),
      sourceReference: Value(parsed.sourceReference),
      rawMessage: Value(parsed.rawMessage),
      isConfirmed: const Value(true),
      createdAt: now,
      updatedAt: now,
    );

    final id = await db.transactionDao.insertSmsTransactionIfNew(companion);

    // A `null` id means the row already existed (duplicate).
    if (id == null) return _Outcome.skipped;

    final transfer = await _maybeMarkTransfer(
      db,
      type: parsed.type,
      amountMinor: parsed.amountMinor,
      date: parsed.transactionDate,
      newId: id,
    );

    return _Outcome(inserted: true, transfer: transfer);
  }

  /// The account a notification's transactions belong to.
  ///
  /// Wallet notifications arrive from an app package, not from an account the
  /// user set up, so the account is auto-created the first time a notification
  /// from that wallet is recorded. Without this the transaction would be
  /// stored with no account and stay hidden from every list and total, which
  /// reads to the user as "the import did nothing".
  Future<FinancialSource> _sourceFor(
    AppDatabase db,
    WalletNotificationPayload payload,
    ParsedWalletNotification parsed,
  ) async {
    final logoPath = 'app://${parsed.packageName}';

    final existing = await db.financialSourceDao.getSourceByLogoPath(logoPath);
    if (existing != null) return existing;

    final now = DateTime.now();

    final id = await db.financialSourceDao.insertSource(
      FinancialSourcesCompanion.insert(
        name: _walletDisplayName(payload, parsed),
        type: 'wallet',
        logoPath: Value(logoPath),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final created = await db.financialSourceDao.getSourceById(id);

    if (created == null) {
      throw StateError('Wallet account for $logoPath was not created.');
    }

    return created;
  }

  /// Display name for an auto-created wallet account: the name the Android
  /// layer reported, then the built-in catalog, then the raw package name.
  String _walletDisplayName(
    WalletNotificationPayload payload,
    ParsedWalletNotification parsed,
  ) {
    final reported = payload.walletName?.trim() ?? '';
    if (reported.isNotEmpty) return reported;

    for (final wallet in WalletCatalog.fallback) {
      if (wallet.packageName == parsed.packageName) return wallet.name;
    }

    return parsed.packageName;
  }

  /// Pairs a wallet credit with its matching bank debit as an internal
  /// transfer, so money moved between the user's own accounts is not counted
  /// as both an expense and an income.
  Future<bool> _maybeMarkTransfer(
    AppDatabase db, {
    required String type,
    required int amountMinor,
    required DateTime date,
    required int newId,
  }) async {
    // Only an incoming credit can be the receiving leg of a top-up.
    if (type != 'income') return false;

    final counterpart = await db.transactionDao.findTransferCounterpart(
      amountMinor: amountMinor,
      counterpartType: 'expense',
      around: date,
      window: transferWindow,
    );

    if (counterpart == null) return false;

    await db.transactionDao.markAsTransfer(counterpart.id);
    await db.transactionDao.markAsTransfer(newId);

    return true;
  }
}
