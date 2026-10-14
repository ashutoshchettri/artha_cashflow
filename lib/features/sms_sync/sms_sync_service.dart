
import 'dart:io';

import 'package:another_telephony/telephony.dart' hide Value;
import 'package:drift/drift.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/currency/currency.dart';
import '../../core/database/app_database.dart';
import 'custom_sms_template.dart';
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
          db: db,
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
        db: db,
        body: body,
        sender: sender,
        timestamp: timestamp,
      );
    } finally {
      await db.close();
    }
  }

  Future<bool> _importMessage({
    required AppDatabase db,
    required String? body,
    required String? sender,
    required int? timestamp,
  }) async {
    final normalizedSender = sender?.trim();

    if (normalizedSender == null || normalizedSender.isEmpty) {
      return false;
    }

    final now = DateTime.now();

    final provider = await db.smsProviderDao.recordProvider(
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

    // Custom templates win over the built-in parser so users can teach Artha
    // formats the default parser does not understand. Templates whose account
    // was deleted are ignored.
    final currencyCode = await _getCurrencyCode(db);
    final currency = currencyFromCode(currencyCode);

    var parsed = await _parseWithTemplates(
      db: db,
      body: body,
      sender: normalizedSender,
      receivedAt: receivedAt,
      currency: currency,
    );

    parsed ??= SmsTransactionParser.parse(
      body: body,
      sender: normalizedSender,
      receivedAt: receivedAt,
      currency: currency,
    );

    if (parsed == null) return false;

    final companion = TransactionsCompanion.insert(
      type: parsed.type,
      amountMinor: parsed.amountMinor,
      transactionDate: parsed.transactionDate,
      financialSourceId:
          Value(parsed.financialSourceId ?? provider.financialSourceId),
      merchant: Value(parsed.merchant),
      source: const Value('sms'),
      sourceReference: Value(parsed.sourceReference),
      rawMessage: Value(parsed.rawMessage),
      isConfirmed: const Value(true),
      createdAt: now,
      updatedAt: now,
    );

    final id = await db.transactionDao.insertSmsTransactionIfNew(companion);
    return id != null;
  }

  /// Tries the user's custom templates in order and returns the first parse
  /// that succeeds. Templates pointing at a deleted or inactive account are
  /// skipped.
  Future<ParsedSmsTransaction?> _parseWithTemplates({
    required AppDatabase db,
    required String body,
    required String sender,
    required DateTime receivedAt,
    Currency? currency,
    String currencySymbol = '',
  }) async {
    final raw = await db.appSettingsDao.getValue(smsTemplatesSettingKey);
    final templates = decodeSmsTemplates(raw);

    if (templates.isEmpty) return null;

    Set<int>? activeIds;

    for (final template in templates) {
      final targetId = template.financialSourceId;

      activeIds ??=
          (await db.financialSourceDao.getActiveSources()).map((s) => s.id).toSet();

      if (!activeIds.contains(targetId)) continue;

      final parsed = SmsTemplateEngine.parse(
        template: template,
        body: body,
        sender: sender,
        receivedAt: receivedAt,
        currency: currency,
        currencySymbol: currencySymbol,
      );

      if (parsed != null) return parsed;
    }

    return null;
  }

  /// Reads the stored currency code from app settings or shared preferences.
  /// Returns the code or null when the setting cannot be read.
  Future<String?> _getCurrencyCode(AppDatabase db) async {
    try {
      final code = await db.appSettingsDao.getValue('currency_code');
      if (code != null && code.isNotEmpty) return code;
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('currency_code');
    } catch (_) {
      return null;
    }
  }
}

@pragma('vm:entry-point')
Future<void> smsBackgroundMessageHandler(SmsMessage message) async {
  final prefs = await SharedPreferences.getInstance();

  if (!(prefs.getBool(smsAutoSyncKey) ?? false)) return;

  final db = AppDatabase();

  try {
    await SmsSyncService.instance._importMessage(
      db: db,
      body: message.body,
      sender: message.address,
      timestamp: message.date,
    );
  } finally {
    await db.close();
  }
}
