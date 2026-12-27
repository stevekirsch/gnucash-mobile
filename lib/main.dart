import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/number_symbols_data.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:gnucash_mobile/providers/accounts.dart';
import 'package:gnucash_mobile/providers/transactions.dart';
import 'package:gnucash_mobile/widgets/export.dart';
import 'package:gnucash_mobile/widgets/favorites.dart';
import 'package:gnucash_mobile/widgets/intro.dart';
import 'package:gnucash_mobile/widgets/list_of_accounts.dart';
import 'package:gnucash_mobile/widgets/transaction_form.dart';
import 'package:provider/provider.dart';

import 'constants.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AccountsModel()),
        ChangeNotifierProvider(create: (context) => TransactionsModel()),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: Constants.appName,
      theme: Constants.lightTheme,
      darkTheme: Constants.darkTheme,
      home: MyHomePage(title: 'Accounts'),
      supportedLocales: numberFormatSymbols.keys
          .where((key) => key.toString().contains('_'))
          .map((key) => key.toString().split('_'))
          .map((split) => Locale(split[0], split[1]))
          .toList(),
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}

class MyHomePage extends StatefulWidget {
  MyHomePage({Key? key, required this.title}) : super(key: key);

  final String title;

  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final savedAccounts = <Account>[];

  @override
  Widget build(BuildContext context) {
    return Consumer<AccountsModel>(
      builder: (context, accountsModel, child) {
        return FutureBuilder<List<Account>>(
          future: Provider.of<AccountsModel>(context, listen: false).accounts,
          builder: (context, AsyncSnapshot<List<Account>> snapshot) {
            final accounts = snapshot.data ?? <Account>[];
            final _hasImported = accounts.length > 0;

            return Scaffold(
              appBar: AppBar(
                backgroundColor: Constants.darkBG,
                title: Text(widget.title),
              ),
              body: _hasImported ? ListOfAccounts(accounts: accounts) : Intro(),
              drawer: Drawer(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: <Widget>[
                    DrawerHeader(
                      child: Text(
                        "GnuCash Mobile",
                        style: TextStyle(
                          color: Constants.lightPrimary,
                          fontSize: 20,
                        ),
                      ),
                      decoration: BoxDecoration(color: Constants.darkBG),
                    ),
                    ListTile(
                      title: Text('Import Accounts'),
                      onTap: () async {
                        if (_hasImported) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Accounts already imported. Please remove them first.",
                              ),
                            ),
                          );
                          Navigator.pop(context);
                          return;
                        }

                        try {
                          final file = await FilePicker.pickFile(
                            type: FileType.custom,
                            allowedExtensions: ['csv'],
                          );
                          if (file == null || !context.mounted) return;
                          final contents = utf8.decode(
                            await file.readAsBytes(),
                          );
                          if (!context.mounted) return;
                          await Provider.of<AccountsModel>(
                            context,
                            listen: false,
                          ).addAll(contents);
                          if (context.mounted) Navigator.pop(context);
                        } catch (_) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Oops, something went wrong while importing. Please correct any errors in your Accounts CSV and try again.",
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    ListTile(
                      title: Text('Export'),
                      onTap: () async {
                        final _success = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(builder: (context) => Export()),
                        );

                        if (context.mounted && _success == true) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("Transactions exported!")),
                          );
                        }
                      },
                    ),
                    ListTile(
                      title: Text('Favorites'),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => Favorites()),
                        );
                      },
                    ),
                    ListTile(
                      title: Text('Delete Accounts'),
                      onTap: () {
                        _showConfirm(
                          context,
                          'Are you sure you want to delete accounts?',
                          () {
                            Provider.of<AccountsModel>(
                              context,
                              listen: false,
                            ).removeAll();
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Accounts deleted.")),
                            );
                          },
                          () {
                            Navigator.of(context).pop();
                          },
                        );
                      },
                    ),
                    FutureBuilder<List<Transaction>?>(
                      future: Provider.of<TransactionsModel>(
                        context,
                        listen: true,
                      ).transactions,
                      builder:
                          (
                            context,
                            AsyncSnapshot<List<Transaction>?> snapshot,
                          ) {
                            final entries = snapshot.data ?? [];
                            final ids = entries
                                .map((entry) => entry.id)
                                .toSet();
                            final count = ids.length;
                            return ListTile(
                              title: Text('Delete $count Transaction(s)'),
                              onTap: () {
                                final state = snapshot.connectionState;
                                final loaded = state == ConnectionState.done;
                                if (snapshot.hasError || !loaded) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Transactions are not available.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                if (snapshot.data?.isEmpty ?? true) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "No transactions to delete.",
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                _showConfirm(
                                  context,
                                  'Are you sure you want to delete transactions?',
                                  () async {
                                    Navigator.pop(context);
                                    try {
                                      await context
                                          .read<TransactionsModel>()
                                          .removeAll();
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Transactions deleted.',
                                              ),
                                            ),
                                          );
                                    } catch (_) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Could not delete transactions.',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  () {
                                    Navigator.of(context).pop();
                                  },
                                );
                              },
                            );
                          },
                    ),
                  ],
                ),
              ),
              floatingActionButton: _hasImported
                  ? Builder(
                      builder: (context) {
                        return FloatingActionButton(
                          backgroundColor: Constants.darkBG,
                          child: Icon(Icons.add),
                          onPressed: () async {
                            final _success = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TransactionForm(),
                              ),
                            );

                            if (context.mounted && _success == true) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Transaction created!")),
                              );
                            }
                          },
                        );
                      },
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  Future<void> _showConfirm(
    BuildContext context,
    String message,
    Function() onConfirm,
    Function() onCancel,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Confirm'),
          content: SingleChildScrollView(
            child: Column(children: <Widget>[Text(message)]),
          ),
          actions: <Widget>[
            TextButton(child: Text('Yes'), onPressed: onConfirm),
            TextButton(child: Text('No'), onPressed: onCancel),
          ],
        );
      },
    );
  }
}
