import 'package:flutter/material.dart';
import 'package:gnucash_mobile/providers/transactions.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TransactionsView extends StatelessWidget {
  final List<Transaction> transactions;

  TransactionsView({Key? key, required this.transactions}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final _simpleCurrencyNumberFormat = NumberFormat.simpleCurrency(
      locale: Localizations.localeOf(context).toString(),
    );

    return Consumer<TransactionsModel>(
      builder: (context, transactions, child) {
        final _transactionsBuilder = ListView.builder(
          itemBuilder: (context, index) {
            if (index.isOdd) {
              return Divider();
            }

            final int i = index ~/ 2;
            if (i >= this.transactions.length) {
              return null;
            }

            final _transaction = this.transactions[i];
            final amount = _transaction.amount;
            final _simpleCurrencyValue = amount == null
                ? "Invalid amount"
                : _simpleCurrencyNumberFormat.format(amount);
            return Dismissible(
              background: Container(color: Colors.red),
              key: ValueKey((_transaction.id, _transaction.fullAccountName, i)),
              confirmDismiss: (direction) async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Delete transaction?'),
                    content: const Text('Both entries will be removed.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return false;
                try {
                  final removed = await transactions.remove(_transaction);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          removed
                              ? 'Transaction removed.'
                              : 'Transaction no longer exists.',
                        ),
                      ),
                    );
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not remove transaction.'),
                      ),
                    );
                  }
                }
                // The provider updates the list after persistence succeeds.
                return false;
              },
              child: ListTile(
                title: Text(_transaction.description),
                trailing: Text(_simpleCurrencyValue),
              ),
            );
          },
          padding: EdgeInsets.all(16.0),
          shrinkWrap: true,
        );

        return Container(
          child: this.transactions.length > 0
              ? _transactionsBuilder
              : Center(child: Text("No transactions.")),
        );
      },
    );
  }
}
