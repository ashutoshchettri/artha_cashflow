
import 'dart:io';

import 'package:another_telephony/telephony.dart' hide Value;
import 'package:drift/drift.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/app_database.dart';
import '../../core/database/daos/transaction_dao.dart';
import '../../core/database/daos/sms_provider_dao.dart';
import 'sms_transaction_parser.dart';

const smsAutoSyncKey = 'sms_auto_sync_enabled';
const smsLastSyncKey = 'sms_last_sync_at';

class SmsSyncResult {
  final int imported;
  final int skipped;

  const SmsSyncResult({
    required this.imported,
    required this.skipped,
  });
}

class SmsSyncService {
  SmsSyncService._();

  static final SmsSyncService instance = SmsSyncService._();

  final Telephony _telephony = Telephony.instance;

  static bool _listenerStarted = false;

  static void Function()? onTransactionImported;

  Future<bool> getAutomaticSyncEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(smsAutoSyncKey) ?? false;
  }

  Future<bool> setAutomaticSyncEnabled(bool enabled) async {
    if (!Platform.isAndroid) return false;

    if (enabled) {
      final permission = await Permission.sms.request();
      if (!permission.isGranted) return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(smsAutoSyncKey, enabled);

    if (enabled) {
      _startListener();
    }

    return true;
  }

  Future<void> initializeIfEnabled() async {
    if (!Platform.isAndroid) return;

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(smsAutoSyncKey) ?? false;

    if (!enabled) return;

    if (await Permission.sms.isGranted) {
      _startListener();
    }
  }

  void _startListener() {
    if (_listenerStarted || !Platform.isAndroid) return;

    _listenerStarted = true;

    _telephony.listenIncomingSms(
      onNewMessage: (message) async {
        final prefs = await SharedPreferences.getInstance();

        if (!(prefs.getBool(smsAutoSyncKey) ?? false)) return;

        final imported = await _processIncomingMessage(
          body: message.body,
          sender: message.address,
          timestamp: message.date,
        );

        if (imported) {
          onTransactionImported?.call();
        }
      },
      onBackgroundMessage: smsBackgroundMessageHandler,
    );
  }

  Future<SmsSyncResult> syncInbox() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('SMS sync is only available on Android.');
    }

    final permission = await Permission.sms.request();

    if (!permission.isGranted) {
      throw StateError(
        'SMS permission was not granted. '
            'Allow SMS access in Android settings.',
      );
    }

    final messages = await _telephony.getInboxSms(
      columns: [
        SmsColumn.ID,
        SmsColumn.ADDRESS,
        SmsColumn.BODY,
        SmsColumn.DATE,
      ],
    );

    final db = AppDatabase();
    var imported = 0;
    var skipped = 0;

    try {
      for (final message in messages) {
        final result = await _importMessage(
          transactionDao: db.transactionDao,
          providerDao: db.smsProviderDao,
          body: message.body,
          sender: message.address,
          timestamp: message.date,
        );

        if (result) {
          imported++;
        } else {
          skipped++;
        }
      }
    } finally {
      await db.close();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      smsLastSyncKey,
      DateTime.now().toIso8601String(),
    );

    return SmsSyncResult(
      imported: imported,
      skipped: skipped,
    );
  }

  Future<bool> _processIncomingMessage({
    required String? body,
    required String? sender,
    required int? timestamp,
  }) async {
    final db = AppDatabase();

    try {
      return await _importMessage(
        transactionDao: db.transactionDao,
        providerDao: db.smsProviderDao,
        body: body,
        sender: sender,
        timestamp: timestamp,
      );
    } finally {
      await db.close();
    }
  }

  Future<bool> _importMessage({
    required TransactionDao transactionDao,
    required SmsProviderDao providerDao,
    required String? body,
    required String? sender,
    required int? timestamp,
  }) async {
    final normalizedSender = sender?.trim();

    if (normalizedSender == null || normalizedSender.isEmpty) {
      return false;
    }

    final now = DateTime.now();

    final provider = await providerDao.recordProvider(
      senderId: normalizedSender,
      displayName: normalizedSender,
      now: now,
    );

    if (body == null || body.trim().isEmpty) {
      return false;
    }

    final receivedAt = timestamp == null
        ? now
        : DateTime.fromMillisecondsSinceEpoch(timestamp);

    final parsed = SmsTransactionParser.parse(
      body: body,
      sender: normalizedSender,
      receivedAt: receivedAt,
    );

    if (parsed == null) return false;

    final companion = TransactionsCompanion.insert(
      type: parsed.type,
      amountMinor: parsed.amountMinor,
      transactionDate: parsed.transactionDate,
      financialSourceId: Value(provider.financialSourceId),
      merchant: Value(parsed.merchant),
      source: const Value('sms'),
      sourceReference: Value(parsed.sourceReference),
      rawMessage: Value(parsed.rawMessage),
      isConfirmed: const Value(true),
      createdAt: now,
      updatedAt: now,
    );

    final id = await transactionDao.insertSmsTransactionIfNew(companion);
    return id != null;
  }
}

@pragma('vm:entry-point')
Future<void> smsBackgroundMessageHandler(SmsMessage message) async {
  final prefs = await SharedPreferences.getInstance();

  if (!(prefs.getBool(smsAutoSyncKey) ?? false)) return;

  final sender = message.address?.trim();

  if (sender == null || sender.isEmpty) return;

  final db = AppDatabase();

  try {
    final now = DateTime.now();

    final provider = await db.smsProviderDao.recordProvider(
      senderId: sender,
      displayName: sender,
      now: now,
    );

    final body = message.body;

    if (body == null || body.trim().isEmpty) return;

    final timestamp = message.date;
    final receivedAt = timestamp == null
        ? now
        : DateTime.fromMillisecondsSinceEpoch(timestamp);

    final parsed = SmsTransactionParser.parse(
      body: body,
      sender: sender,
      receivedAt: receivedAt,
    );

    if (parsed == null) return;

    await db.transactionDao.insertSmsTransactionIfNew(
      TransactionsCompanion.insert(
        type: parsed.type,
        amountMinor: parsed.amountMinor,
        transactionDate: parsed.transactionDate,
        financialSourceId: Value(provider.financialSourceId),
        merchant: Value(parsed.merchant),
        source: const Value('sms'),
        sourceReference: Value(parsed.sourceReference),
        rawMessage: Value(parsed.rawMessage),
        isConfirmed: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
    );
  } finally {
    await db.close();
  }
}
