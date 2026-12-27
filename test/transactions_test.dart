import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gnucash_mobile/providers/transactions.dart';

void main() {
  test('legacy transaction CSV retains optional blanks and signed amounts', () {
    final rows = [
      [
        '2026-01-01',
        'test-id',
        '',
        'Synthetic, purchase',
        '',
        '',
        '',
        '',
        '',
        'Assets:Test Bank',
        'Test Bank',
        '',
        '-12.34',
        'n',
        '',
        '',
      ],
      [
        '',
        'test-id',
        '',
        'Synthetic, purchase',
        '',
        '',
        '',
        '',
        '',
        'Expenses:Test',
        'Test',
        '',
        '12.34',
        'n',
        '',
        '',
      ],
    ];
    final csv = const ListToCsvConverter(eol: '\n').convert(rows);
    final parsed = const CsvToListConverter(
      eol: '\n',
      shouldParseNumbers: false,
    ).convert(csv);
    final transactions = parsed.map(Transaction.fromList).toList();
    expect(transactions.map((entry) => entry.id), ['test-id', 'test-id']);
    expect(transactions.first.description, 'Synthetic, purchase');
    expect(transactions.first.number, isNull);
    expect(transactions.first.toList()[2], '');
    expect(transactions.first.amount, -12.34);
    expect(transactions.last.amount, 12.34);
    expect(
      transactions.fold<double>(0, (sum, entry) => sum + entry.amount!),
      0,
    );
  });

  test('new purchases use positive debit and negative credit', () {
    final debit = Transaction();
    final credit = Transaction();
    Transaction.setDebitCreditAmounts(
      debit: debit,
      credit: credit,
      magnitude: 25,
      formattedAmount: '\$25.00',
    );
    expect(debit.amount, 25);
    expect(debit.amountWithSymbol, '\$25.00');
    expect(credit.amount, -25);
    expect(credit.amountWithSymbol, '-\$25.00');
    expect(
      () => Transaction.setDebitCreditAmounts(
        debit: debit,
        credit: credit,
        magnitude: -25,
        formattedAmount: '-25',
      ),
      throwsArgumentError,
    );
  });

  List<Transaction> purchase(String id, {String description = 'Purchase'}) {
    final credit = Transaction()
      ..id = id
      ..date = '2026-01-01'
      ..description = description
      ..fullAccountName = 'Liabilities:Test Card'
      ..accountName = 'Test Card';
    final debit = Transaction()
      ..id = id
      ..description = description
      ..fullAccountName = 'Expenses:Test Groceries'
      ..accountName = 'Test Groceries';
    Transaction.setDebitCreditAmounts(
      debit: debit,
      credit: credit,
      magnitude: 12.34,
      formattedAmount: '12.34',
    );
    return [credit, debit];
  }

  group('transaction CSV persistence', () {
    late Directory directory;
    late File file;
    late TransactionsModel model;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('gnucash-test-');
      file = File('${directory.path}/transactions.csv');
      model = TransactionsModel(storageFile: file);
    });

    tearDown(() async {
      model.dispose();
      await directory.delete(recursive: true);
    });

    test(
      'concurrent saves persist complete groups and reject duplicate IDs',
      () async {
        expect(await model.transactions, isEmpty);
        await Future.wait([
          model.addAll(purchase('one')),
          model.addAll(purchase('two')),
        ]);
        final reopened = TransactionsModel(storageFile: file);
        addTearDown(reopened.dispose);
        final entries = (await reopened.transactions)!;
        expect(entries.map((entry) => entry.id), ['one', 'one', 'two', 'two']);
        final before = await file.readAsString();
        await expectLater(model.addAll(purchase('one')), throwsStateError);
        expect(await file.readAsString(), before);
      },
    );

    test(
      'exact deletion preserves similar IDs, legacy signs and text',
      () async {
        final legacy = purchase(
          'txn-10',
          description: '  txn-1, "quoted"\nline  ',
        );
        // Existing signs must remain as recorded, even if reversed.
        legacy.first.amount = 12.34;
        legacy.last.amount = -12.34;
        final rows = [
          ...purchase('txn-1').map((entry) => entry.toList()),
          ...legacy.map((entry) => entry.toList()),
        ];
        await file.writeAsString(
          const ListToCsvConverter(eol: '\n').convert(rows),
        );
        expect(await model.remove(purchase('txn-1').first), isTrue);
        expect(await model.remove(purchase('txn-1').first), isFalse);
        final reopened = TransactionsModel(storageFile: file);
        addTearDown(reopened.dispose);
        final remaining = (await reopened.transactions)!;
        expect(remaining.map((entry) => entry.id), ['txn-10', 'txn-10']);
        expect(remaining.first.description, legacy.first.description);
        expect(remaining.first.amount, 12.34);
        expect(remaining.last.amount, -12.34);
        final export = (await reopened.readTransactionsCsv())!;
        expect(export, contains('Transaction ID'));
        expect(export, contains('txn-10'));
        expect(await file.exists(), isTrue);
      },
    );

    test(
      'malformed storage blocks reads and mutations without data loss',
      () async {
        const corrupt = 'not,a,valid,csv\n';
        await file.writeAsString(corrupt);
        await expectLater(model.transactions, throwsFormatException);
        await expectLater(model.addAll(purchase('one')), throwsFormatException);
        await expectLater(model.removeAll(), throwsFormatException);
        expect(await file.readAsString(), corrupt);

        // A rejected operation does not poison the serialized queue.
        await file.writeAsString('');
        await model.addAll(purchase('one'));
        expect((await model.transactions)!.length, 2);
        await model.removeAll();
        expect(await model.transactions, isEmpty);
        expect(await model.readTransactionsCsv(), isNull);
      },
    );
  });
}
