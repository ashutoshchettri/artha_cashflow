import 'package:artha_cashflow/core/currency/currency.dart';
import 'package:artha_cashflow/features/sms_sync/custom_sms_template.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const expenseTemplate = SmsCustomTemplate(
    id: 'tpl_1',
    exampleSms: 'Global Bank: Rs. 1500.00 debited from A/C 1234567890 on '
        '14/10/2026 10:30:22. Avl Bal Rs. 25000.00. Remarks: KFC Payment',
    financialSourceId: 7,
  );

  const incomeTemplate = SmsCustomTemplate(
    id: 'tpl_2',
    exampleSms: 'Global Bank: Rs. 8000.00 deposited to A/C 1234567890 on '
        '14/10/2026 09:00:00. Remarks: Salary',
    financialSourceId: 3,
  );

  group('SmsTemplateEngine.analyze', () {
    test('detects an expense with amount, date and remarks', () {
      final analysis = SmsTemplateEngine.analyze(expenseTemplate.exampleSms);

      expect(analysis.isValid, isTrue);
      expect(analysis.type, 'expense');
      expect(analysis.amountMinor, 150000);
      expect(analysis.transactionDate, isNotNull);
      expect(analysis.remarks, 'KFC Payment');
    });

    test('detects an income message', () {
      final analysis = SmsTemplateEngine.analyze(incomeTemplate.exampleSms);

      expect(analysis.isValid, isTrue);
      expect(analysis.type, 'income');
      expect(analysis.amountMinor, 800000);
    });

    test('rejects an empty example', () {
      final analysis = SmsTemplateEngine.analyze('   ');

      expect(analysis.isValid, isFalse);
      expect(analysis.error, isNotNull);
    });

    test('rejects an example without a clear direction', () {
      final analysis = SmsTemplateEngine.analyze(
        'Global Bank: Rs. 1500.00 for A/C 1234567890',
      );

      expect(analysis.isValid, isFalse);
    });

    test('rejects an example with both expense and income wording', () {
      final analysis = SmsTemplateEngine.analyze(
        'Rs. 1500.00 debited. Reversed and credited back.',
      );

      expect(analysis.isValid, isFalse);
    });

    test('rejects an example without an amount', () {
      final analysis = SmsTemplateEngine.analyze(
        'Global Bank: your account was debited today',
      );

      expect(analysis.isValid, isFalse);
    });

    test('reads an amount without a currency symbol via its label', () {
      final analysis = SmsTemplateEngine.analyze(
        'XYZ Bank alert: Amount 2,250.50 paid at Store on 2/3/2026',
      );

      expect(analysis.isValid, isTrue);
      expect(analysis.amountMinor, 225050);
    });

    test('works without a date or remarks marker', () {
      final analysis = SmsTemplateEngine.analyze(
        'Wallet: Rs. 350 paid successfully',
      );

      expect(analysis.isValid, isTrue);
      expect(analysis.type, 'expense');
      expect(analysis.amountMinor, 35000);
      expect(analysis.transactionDate, isNull);
      expect(analysis.remarks, isNull);
      expect(analysis.dateGroup, isNull);
      expect(analysis.remarksGroup, isNull);
    });

    test('detects amount for various currencies based on configured currency', () {
      final usd = currencyFromCode('USD');
      final eur = currencyFromCode('EUR');
      final gbp = currencyFromCode('GBP');
      final inr = currencyFromCode('INR');
      final bdt = currencyFromCode('BDT');
      final jpy = currencyFromCode('JPY');
      final npr = currencyFromCode('NPR');

      // USD with $
      final usdAnalysis = SmsTemplateEngine.analyze(
        'Chase: Your card was debited by \$45.50 on 14/10/2026. Remarks: Starbucks',
        currency: usd,
      );
      expect(usdAnalysis.isValid, isTrue);
      expect(usdAnalysis.type, 'expense');
      expect(usdAnalysis.amountMinor, 4550);
      expect(usdAnalysis.remarks, 'Starbucks');

      // USD with code
      final usdCodeAnalysis = SmsTemplateEngine.analyze(
        'Alert: Paid USD 120.00 at Apple Store. Remarks: Gadgets',
        currency: usd,
      );
      expect(usdCodeAnalysis.isValid, isTrue);
      expect(usdCodeAnalysis.amountMinor, 12000);

      // EUR with €
      final eurAnalysis = SmsTemplateEngine.analyze(
        'BNP: Account debited with €32.90 on 14/10/2026. Details: Bistro',
        currency: eur,
      );
      expect(eurAnalysis.isValid, isTrue);
      expect(eurAnalysis.amountMinor, 3290);
      expect(eurAnalysis.remarks, 'Bistro');

      // GBP with £
      final gbpAnalysis = SmsTemplateEngine.analyze(
        'Barclays: Paid £85.00 to Tesco. Details: Groceries',
        currency: gbp,
      );
      expect(gbpAnalysis.isValid, isTrue);
      expect(gbpAnalysis.amountMinor, 8500);

      // INR with ₹
      final inrAnalysis = SmsTemplateEngine.analyze(
        'HDFC Bank: ₹1,500.00 debited from A/C 9999. Remarks: Swiggy',
        currency: inr,
      );
      expect(inrAnalysis.isValid, isTrue);
      expect(inrAnalysis.amountMinor, 150000);

      // BDT with ৳ and TK
      final bdtAnalysis = SmsTemplateEngine.analyze(
        'bKash: Paid TK 500 successfully. Remarks: Bazar',
        currency: bdt,
      );
      expect(bdtAnalysis.isValid, isTrue);
      expect(bdtAnalysis.amountMinor, 50000);

      // JPY with ¥
      final jpyAnalysis = SmsTemplateEngine.analyze(
        'Spent ¥2,500 at Uniqlo on 14/10/2026. Remarks: Clothes',
        currency: jpy,
      );
      expect(jpyAnalysis.isValid, isTrue);
      expect(jpyAnalysis.amountMinor, 250000);

      // NPR with NRs
      final nprAnalysis = SmsTemplateEngine.analyze(
        'Nabil Bank: NRs. 2500 debited from account. Remarks: Lunch',
        currency: npr,
      );
      expect(nprAnalysis.isValid, isTrue);
      expect(nprAnalysis.amountMinor, 250000);
    });
  });

  group('SmsTemplateEngine.parse', () {
    test('parses another message of the same format', () {
      final receivedAt = DateTime(2026, 10, 14, 12, 0, 0);

      final parsed = SmsTemplateEngine.parse(
        template: expenseTemplate,
        body: 'Global Bank: Rs. 2,750.50 debited from A/C 1234567890 on '
            '15/10/2026 18:05:10. Avl Bal Rs. 22249.50. '
            'Remarks: Uber Ride',
        sender: 'GBANK',
        receivedAt: receivedAt,
      );

      expect(parsed, isNotNull);
      expect(parsed!.type, 'expense');
      expect(parsed.amountMinor, 275050);
      expect(parsed.merchant, 'Uber Ride');
      expect(parsed.transactionDate.year, 2026);
      expect(parsed.transactionDate.day, 15);
      expect(parsed.financialSourceId, 7);
      expect(parsed.rawMessage, contains('Uber Ride'));
    });

    test('income template parses deposits into its own account', () {
      final parsed = SmsTemplateEngine.parse(
        template: incomeTemplate,
        body: 'Global Bank: Rs. 9000.00 deposited to A/C 1234567890 on '
            '16/10/2026 08:15:00. Remarks: Refund',
        sender: 'GBANK',
        receivedAt: DateTime(2026, 10, 16),
      );

      expect(parsed, isNotNull);
      expect(parsed!.type, 'income');
      expect(parsed.amountMinor, 900000);
      expect(parsed.merchant, 'Refund');
      expect(parsed.financialSourceId, 3);
    });

    test('tolerates different reference numbers and spacing', () {
      final parsed = SmsTemplateEngine.parse(
        template: expenseTemplate,
        body: 'Global Bank: Rs.500.00 debited from A/C 9876543210 on '
            '15/10/2026 09:00:00. Avl Bal Rs. 1000.00. '
            'Remarks: Mobile Top-up',
        sender: 'GBANK',
        receivedAt: DateTime(2026, 10, 15),
      );

      expect(parsed, isNotNull);
      expect(parsed!.amountMinor, 50000);
      expect(parsed.merchant, 'Mobile Top-up');
    });

    test('falls back to the received time when the date is unreadable', () {
      final receivedAt = DateTime(2026, 10, 14, 12, 34, 56);

      final parsed = SmsTemplateEngine.parse(
        template: expenseTemplate,
        body: 'Global Bank: Rs. 100.00 debited from A/C 1234567890 on '
            '99/99/9999 99:99:99. Avl Bal Rs. 1.00. Remarks: Test',
        sender: 'GBANK',
        receivedAt: receivedAt,
      );

      expect(parsed, isNotNull);
      expect(parsed!.transactionDate, receivedAt);
    });

    test('rejects a message of a different format', () {
      final parsed = SmsTemplateEngine.parse(
        template: expenseTemplate,
        body: 'Congrats! You have won a prize. Call 9800000000 to claim.',
        sender: 'GBANK',
        receivedAt: DateTime(2026, 10, 14),
      );

      expect(parsed, isNull);
    });

    test('rejects an ambiguous message', () {
      final parsed = SmsTemplateEngine.parse(
        template: expenseTemplate,
        body: 'Global Bank: Rs. 100.00 debited from A/C 1234567890 on '
            '15/10/2026 10:00:00. Reversed and credited back. '
            'Remarks: Reversal',
        sender: 'GBANK',
        receivedAt: DateTime(2026, 10, 15),
      );

      expect(parsed, isNull);
    });

    test('rejects a message whose amount does not fit the template', () {
      final parsed = SmsTemplateEngine.parse(
        template: expenseTemplate,
        body: 'Global Bank alert: maintenance on 15/10/2026. '
            'Remarks: Notice',
        sender: 'GBANK',
        receivedAt: DateTime(2026, 10, 15),
      );

      expect(parsed, isNull);
    });

    test('parses DR/CR abbreviations case-sensitively', () {
      final template = const SmsCustomTemplate(
        id: 'tpl_3',
        exampleSms: 'Acme Pay: Amount 500 DR avail 12/5/2026 Info: Groceries',
        financialSourceId: 2,
      );

      final parsed = SmsTemplateEngine.parse(
        template: template,
        body: 'Acme Pay: Amount 750 CR avail 13/5/2026 Info: Cashback',
        sender: 'ACME',
        receivedAt: DateTime(2026, 5, 13),
      );

      expect(parsed, isNotNull);
      expect(parsed!.type, 'income');
      expect(parsed.amountMinor, 75000);
      expect(parsed.merchant, 'Cashback');
    });

    test('an honorific "Dr." does not mark a message as an expense', () {
      final analysis = SmsTemplateEngine.analyze(
        'Clinic Pay: Rs. 500 received from Dr. Sharma for consultation',
      );

      expect(analysis.isValid, isTrue);
      expect(analysis.type, 'income');
    });
  });

  group('template persistence', () {
    test('JSON round-trip preserves templates', () {
      final templates = [expenseTemplate, incomeTemplate];

      final decoded = decodeSmsTemplates(encodeSmsTemplates(templates));

      expect(decoded, hasLength(2));
      expect(decoded.first.id, 'tpl_1');
      expect(decoded.first.exampleSms, expenseTemplate.exampleSms);
      expect(decoded.first.financialSourceId, 7);
      expect(decoded.last.financialSourceId, 3);
    });

    test('malformed data decodes to an empty list', () {
      expect(decodeSmsTemplates(null), isEmpty);
      expect(decodeSmsTemplates(''), isEmpty);
      expect(decodeSmsTemplates('not json'), isEmpty);
      expect(decodeSmsTemplates('{"a": 1}'), isEmpty);
      expect(decodeSmsTemplates('[{"id": 1}]'), isEmpty);
    });
  });
}
