import 'package:flutter/material.dart';
import 'package:gnucash_mobile/providers/accounts.dart';
import 'package:gnucash_mobile/providers/transactions.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../constants.dart';

class TransactionForm extends StatefulWidget {
  final Account? toAccount;

  TransactionForm({Key? key, this.toAccount}) : super(key: key);
  @override
  _TransactionFormState createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  @override
  void initState() {
    super.initState();
    _dateInputController.text = DateFormat.yMd().format(DateTime.now());
  }

  final _key = GlobalKey<FormState>();
  final _visibleAmountInputController = TextEditingController();
  final _dateInputController = TextEditingController();
  // Credit account, debit account
  final _transactions = [Transaction(), Transaction()];
  bool _saving = false;

  @override
  void dispose() {
    _visibleAmountInputController.dispose();
    _dateInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _node = FocusScope.of(context);
    final expenseContext = widget.toAccount?.type == 'EXPENSE';
    final _simpleCurrencyNumberFormat = NumberFormat.simpleCurrency(
      locale: Localizations.localeOf(context).toString(),
    );

    return Consumer<AccountsModel>(
      builder: (context, accounts, child) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Constants.darkBG,
            title: Text("New transaction"),
            leading: Builder(
              builder: (context) {
                return IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => Navigator.pop(context),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                );
              },
            ),
          ),
          body: Form(
            autovalidateMode: AutovalidateMode.disabled,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              children: <Widget>[
                Focus(
                  child: TextFormField(
                    autofocus: true,
                    controller: _visibleAmountInputController,
                    decoration: const InputDecoration(hintText: 'Amount'),
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onEditingComplete: () => _node.nextFocus(),
                    onSaved: (value) {
                      final formatted = value!;
                      final _amount = _simpleCurrencyNumberFormat
                          .parse(formatted)
                          .toDouble();
                      Transaction.setDebitCreditAmounts(
                        debit: _transactions[1],
                        credit: _transactions[0],
                        magnitude: _amount,
                        formattedAmount: formatted,
                      );
                    },
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a valid amount';
                      }

                      try {
                        final amount = _simpleCurrencyNumberFormat.parse(value);
                        if (!amount.isFinite || amount <= 0) {
                          return 'Please enter a positive amount';
                        }
                      } on FormatException {
                        return 'Please enter a valid amount';
                      }
                      return null;
                    },
                  ),
                  onFocusChange: (hasFocus) {
                    if (!hasFocus) {
                      final _rawValue =
                          _visibleAmountInputController.value.text;
                      if (_rawValue.isEmpty) return;
                      final num amount;
                      try {
                        amount = _simpleCurrencyNumberFormat.parse(_rawValue);
                      } on FormatException {
                        return;
                      }
                      if (!amount.isFinite) return;
                      final _simpleCurrencyValue = _simpleCurrencyNumberFormat
                          .format(amount);
                      _visibleAmountInputController.value =
                          _visibleAmountInputController.value.copyWith(
                            text: _simpleCurrencyValue,
                          );
                    }
                  },
                ),
                TextFormField(
                  decoration: const InputDecoration(hintText: 'Description'),
                  onEditingComplete: () => _node.nextFocus(),
                  onSaved: (value) {
                    _transactions[0].description = value ?? '';
                    _transactions[1].description = value ?? '';
                  },
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a valid description';
                    }
                    return null;
                  },
                ),
                FutureBuilder<Account?>(
                  future: Provider.of<AccountsModel>(
                    context,
                    listen: false,
                  ).favoriteCreditAccount,
                  builder: (context, AsyncSnapshot<Account?> snapshot) {
                    return DropdownButtonFormField<Account>(
                      decoration: const InputDecoration(
                        hintText: 'Credit Account',
                      ),
                      isExpanded: true,
                      // TODO: Put recently used first
                      items: accounts.validTransactionAccounts.map((account) {
                        return DropdownMenuItem(
                          value: account,
                          child: Text(
                            account.fullName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {},
                      onSaved: (value) {
                        if (value == null) return;
                        _transactions[0].fullAccountName = value.fullName;
                        _transactions[0].accountName = value.name;
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please enter a valid account to credit.';
                        }
                        return null;
                      },
                      initialValue:
                          (expenseContext
                              ? null
                              : accounts.findValidAccount(
                                  widget.toAccount?.fullName,
                                )) ??
                          accounts.findValidAccount(snapshot.data?.fullName),
                    );
                  },
                ),
                FutureBuilder<Account?>(
                  future: Provider.of<AccountsModel>(
                    context,
                    listen: false,
                  ).favoriteDebitAccount,
                  builder: (context, AsyncSnapshot<Account?> snapshot) {
                    return DropdownButtonFormField<Account>(
                      decoration: const InputDecoration(
                        hintText: 'Debit Account',
                      ),
                      isExpanded: true,
                      // TODO: put recently used first
                      items: accounts.validTransactionAccounts.map((account) {
                        return DropdownMenuItem(
                          value: account,
                          child: Text(account.fullName),
                        );
                      }).toList(),
                      onChanged: (value) {},
                      onSaved: (value) {
                        if (value == null) return;
                        _transactions[1].fullAccountName = value.fullName;
                        _transactions[1].accountName = value.name;
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please enter a valid account to debit';
                        }
                        return null;
                      },
                      initialValue:
                          (expenseContext
                              ? accounts.findValidAccount(
                                  widget.toAccount?.fullName,
                                )
                              : null) ??
                          accounts.findValidAccount(snapshot.data?.fullName),
                    );
                  },
                ),
                TextFormField(
                  decoration: const InputDecoration(hintText: 'Date'),
                  controller: _dateInputController,
                  onSaved: (value) {
                    _transactions[0].date = DateFormat('yyyy-MM-dd')
                        .format(DateFormat.yMd().parse(value!));
                  },
                  onTap: () async {
                    final _now = DateTime.now();
                    final _date = await showDatePicker(
                      context: context,
                      initialDate: _now,
                      firstDate: DateTime(_now.year - 10),
                      lastDate: DateTime(_now.year + 10),
                    );

                    if (_date != null && mounted) {
                      _dateInputController.text = DateFormat.yMd().format(
                        _date,
                      );
                    }
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a valid date';
                    }
                    try {
                      DateFormat.yMd().parse(value);
                    } catch (FormatException) {
                      return 'Please enter a valid date';
                    }

                    return null;
                  },
                ),
                TextFormField(
                  decoration: const InputDecoration(hintText: 'Notes'),
                  textCapitalization: TextCapitalization.sentences,
                  onSaved: (value) {
                    _transactions[0].notes = value;
                  },
                ),
              ],
            ),
            key: _key,
          ),
          floatingActionButton:
              // Builder(builder: (context) {
              FloatingActionButton(
                backgroundColor: Constants.darkBG,
                child: Icon(Icons.save_sharp),
                onPressed: _saving
                    ? null
                    : () async {
                        // Validate will return true if the form is valid, or false if
                        // the form is invalid.
                        final form = _key.currentState;
                        if (form != null && form.validate()) {
                          // Process data.
                          form.save();

                          final id = Transaction.newId();
                          _transactions[0].id = id;
                          _transactions[1].id = id;

                          setState(() => _saving = true);
                          try {
                            await Provider.of<TransactionsModel>(
                              context,
                              listen: false,
                            ).addAll(_transactions);
                            if (context.mounted) Navigator.pop(context, true);
                          } catch (_) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Could not save transaction.'),
                              ),
                            );
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        } else {
                          print("invalid form");
                        }
                      },
              ),
        );
      },
    );
  }
}
