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
}
