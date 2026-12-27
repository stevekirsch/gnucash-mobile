import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gnucash_mobile/providers/accounts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('account JSON retains the original field names and child hierarchy', () {
    final account = Account.fromList([
      'ASSET',
      'Assets',
      'Assets',
      '',
      'Synthetic root',
      '',
      '',
      'CURRENCY',
      'USD',
      'F',
      'F',
      'T',
    ]);
    final child = Account.fromList([
      'BANK',
      'Assets:Test Bank',
      'Test Bank',
      '',
      '',
      '',
      '',
      'CURRENCY',
      'USD',
      'F',
      'F',
      'F',
    ])..parentFullName = 'Assets';
    account.children.add(child);

    final json = jsonDecode(jsonEncode(account)) as Map<String, dynamic>;
    final decoded = Account.fromJson(json);
    expect(decoded.fullName, 'Assets');
    expect(decoded.placeholder, isTrue);
    expect(decoded.children.single.fullName, 'Assets:Test Bank');
    expect(decoded.children.single.parentFullName, 'Assets');
    expect(decoded.children.single.balance, 0.0);
    expect(jsonDecode(jsonEncode(decoded)), json);
  });

  test('account CSV parsing retains numeric-looking account names', () {
    SharedPreferences.setMockInitialValues({});
    final model = AccountsModel();
    addTearDown(model.dispose);
    const csv =
        'Type,Full Name,Name,Code,Description,Color,Notes,'
        'Commodity,Namespace,Hidden,Tax,Placeholder\n'
        'ASSET,Assets,Assets,,,,,USD,CURRENCY,F,F,T\n'
        'BANK,Assets:001,001,,,,,USD,CURRENCY,F,F,F\n';
    final root = model.parseAccountCSV(csv).single;
    expect(root.children.single.name, '001');
    expect(model.findValidAccount('Assets:001'), root.children.single);
    expect(model.findValidAccount('Missing'), isNull);
  });

  test('account totals use GnuCash credit-account display signs', () {
    Account account(String type) => Account.fromList([
      type,
      'Test',
      'Test',
      '',
      '',
      '',
      '',
      'USD',
      'CURRENCY',
      'F',
      'F',
      'F',
    ]);

    for (final type in ['CREDIT', 'PAYABLE', 'LIABILITY', 'EQUITY', 'INCOME']) {
      final creditAccount = account(type);
      expect(creditAccount.displayBalance(-25.0), 25.0, reason: type);
      expect(creditAccount.displayBalance(5.0), -5.0, reason: type);
      expect(creditAccount.displayBalance(0.0).isNegative, isFalse);
    }
    for (final type in ['ASSET', 'BANK', 'CASH', 'RECEIVABLE', 'EXPENSE']) {
      final debitAccount = account(type);
      expect(debitAccount.displayBalance(25.0), 25.0, reason: type);
      expect(debitAccount.displayBalance(-5.0), -5.0, reason: type);
    }
  });
}
