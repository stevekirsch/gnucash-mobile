import 'dart:collection';
import 'dart:io';
import 'dart:math';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class Transaction {
  String? date;
  String id = '';
  int? number;
  String description = '';
  String? notes;
  String? commodityCurrency;
  String? voidReason;
  String? action;
  String? memo;
  String fullAccountName = '';
  String? accountName;
  String? amountWithSymbol;
  double? amount;
  String? reconcile = "n";
  String? reconcileDate;
  int? ratePrice;

  Transaction();

  // GnuCash's Amount column uses positive debits and negative credits.
  static void setDebitCreditAmounts({
    required Transaction debit,
    required Transaction credit,
    required double magnitude,
    required String formattedAmount,
  }) {
    if (!magnitude.isFinite || magnitude <= 0) {
      throw ArgumentError('Transaction amount must be positive and finite.');
    }
    debit.amount = magnitude;
    debit.amountWithSymbol = formattedAmount;
    credit.amount = -magnitude;
    credit.amountWithSymbol = '-$formattedAmount';
  }

  static String newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Transaction.fromList(List<dynamic> items) {
    final fields = items.cast<String>();

    this.date = fields[0];
    this.id = fields[1];
    this.number = int.tryParse(fields[2]);
    this.description = fields[3];
    this.notes = fields[4];
    this.commodityCurrency = fields[5];
    this.voidReason = fields[6];
    this.action = fields[7];
    this.memo = fields[8];
    this.fullAccountName = fields[9];
    this.accountName = fields[10];
    this.amountWithSymbol = fields[11];
    this.amount = double.tryParse(fields[12]);
    this.reconcile = fields[13];
    this.reconcileDate = fields[14];
    this.ratePrice = int.tryParse(fields[15]);
  }

  @override
  String toString() {
    return """Transaction{date: ${this.date}, id: ${this.id}, number: ${this.number}, description: ${this.description}, notes: ${this.notes}, commodityCurrency: ${this.commodityCurrency}, voidReason: ${this.voidReason}, action: ${this.action}, memo: ${this.memo}, fullAccountName: ${this.fullAccountName}, accountName: ${this.accountName}, amountWithSymbol: ${this.amountWithSymbol}, amount: ${this.amount}, reconcile: ${this.reconcile}, reconcileDate: ${this.reconcileDate}, ratePrice: ${this.ratePrice}}""";
  }

  List<dynamic> toList() {
    return [
      this.date ?? "",
      this.id,
      this.number ?? "",
      this.description,
      this.notes ?? "",
      this.commodityCurrency ?? "",
      this.voidReason ?? "",
      this.action ?? "",
      this.memo ?? "",
      this.fullAccountName,
      this.accountName ?? "",
      this.amountWithSymbol ?? "",
      this.amount ?? "",
      this.reconcile ?? "",
      this.reconcileDate ?? "",
      this.ratePrice ?? "",
    ];
  }
}

class TransactionsModel extends ChangeNotifier {
  TransactionsModel({File? storageFile}) : _storageFile = storageFile;

  final File? _storageFile;
  Future<void> _pending = Future<void>.value();
  static const _header =
      'Date,Transaction ID,Number,Description,Notes,Commodity/Currency,'
      'Void Reason,Action,Memo,Full Account Name,Account Name,Amount With Sym.,'
      'Amount Num,Reconcile,Reconcile Date,Rate/Price';

  Future<File> get _localFile async {
    if (_storageFile != null) return _storageFile;
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/transactions.csv');
  }

  // Queue reads and mutations in invocation order, even after a failed write.
  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  // Detect the first record boundary, ignoring newlines inside quoted fields.
  static String _recordEol(String contents) {
    var quoted = false;
    for (var i = 0; i < contents.length; i++) {
      if (contents[i] == '"') quoted = !quoted;
      if (!quoted && contents[i] == '\n') {
        return i > 0 && contents[i - 1] == '\r' ? '\r\n' : '\n';
      }
    }
    return '\n';
  }

  Future<List<List<dynamic>>> _readRows(File file) async {
    if (await FileSystemEntity.type(file.path) ==
        FileSystemEntityType.notFound) {
      return [];
    }
    var contents = await file.readAsString();
    if (contents.startsWith('\uFEFF')) contents = contents.substring(1);
    final eol = _recordEol(contents);
    while (contents.endsWith(eol)) {
      contents = contents.substring(0, contents.length - eol.length);
    }
    if (contents.isEmpty) return [];
    final rows = CsvToListConverter(
      eol: eol,
      shouldParseNumbers: false,
      allowInvalid: false,
    ).convert(contents);
    for (final row in rows) {
      if (row.length != 16 ||
          row[1].toString().trim().isEmpty ||
          row[9].toString().trim().isEmpty ||
          double.tryParse(row[12].toString())?.isFinite != true) {
        throw const FormatException('Invalid stored transaction CSV.');
      }
    }
    return rows;
  }

  static String _encodeRows(List<List<dynamic>> rows) {
    if (rows.isEmpty) return '';
    final csv = const ListToCsvConverter(eol: '\n').convert(rows);
    return '$csv\n';
  }

  // The temporary file lives on the same filesystem as the destination.
  // A complete, flushed replacement is renamed over the old file; an
  // interrupted write before rename leaves the original file unchanged.
  Future<void> _replaceRows(File file, List<List<dynamic>> rows) async {
    await file.parent.create(recursive: true);
    final scratch = await file.parent.createTemp('.transactions-');
    try {
      final replacement = File('${scratch.path}/transactions.csv');
      await replacement.writeAsString(_encodeRows(rows), flush: true);
      await replacement.rename(file.path);
    } finally {
      try {
        await scratch.delete(recursive: true);
      } on FileSystemException {
        // Cleanup failure must not report a committed mutation as failed.
      }
    }
  }

  Map<String, List<Transaction>> _transactionsByAccountFullName = {};

  UnmodifiableMapView<String, List<Transaction>>
  get transactionsByAccountFullName {
    return UnmodifiableMapView(_transactionsByAccountFullName);
  }

  List<Transaction> _indexRows(List<List<dynamic>> rows) {
    final entries = rows.map(Transaction.fromList).toList();
    final index = <String, List<Transaction>>{};
    for (final entry in entries) {
      index.putIfAbsent(entry.fullAccountName, () => []).add(entry);
    }
    _transactionsByAccountFullName = index;
    return entries;
  }

  Future<String?> readTransactionsCsv() => _serialized(() async {
    final rows = await _readRows(await _localFile);
    if (rows.isEmpty) return null;
    return '$_header\n${_encodeRows(rows)}';
  });

  Future<UnmodifiableListView<Transaction>?> get transactions =>
      _serialized(() async {
        final rows = await _readRows(await _localFile);
        return UnmodifiableListView(_indexRows(rows));
      });

  Future<void> addAll(List<Transaction> transactions) => _serialized(() async {
    if (transactions.length != 2) {
      throw ArgumentError('Expected two transaction splits.');
    }
    final first = transactions.first;
    final last = transactions.last;
    final firstAmount = first.amount;
    final lastAmount = last.amount;
    if (first.id.trim().isEmpty ||
        first.id != last.id ||
        first.fullAccountName.trim().isEmpty ||
        last.fullAccountName.trim().isEmpty ||
        first.fullAccountName == last.fullAccountName ||
        firstAmount == null ||
        lastAmount == null ||
        !firstAmount.isFinite ||
        !lastAmount.isFinite ||
        firstAmount == 0 ||
        firstAmount != -lastAmount) {
      throw ArgumentError('Expected distinct accounts and balanced splits.');
    }
    final file = await _localFile;
    final rows = await _readRows(file);
    if (rows.any((row) => row[1] == first.id)) {
      throw StateError('Transaction identifier already exists.');
    }
    // Keep existing raw CSV fields rather than regenerating them from the
    // legacy numeric/display model. Do not reinterpret earlier amounts.
    rows.addAll(
      transactions.map(
        (entry) => entry.toList().map((value) => value.toString()).toList(),
      ),
    );
    await _replaceRows(file, rows);
    _indexRows(rows);
    notifyListeners();
  });

  Future<void> removeAll() => _serialized(() async {
    final file = await _localFile;
    final rows = await _readRows(file);
    if (rows.isNotEmpty) await _replaceRows(file, []);
    _indexRows([]);
    notifyListeners();
  });

  Future<bool> remove(Transaction transaction) => _serialized(() async {
    if (transaction.id.isEmpty) return false;
    final file = await _localFile;
    final rows = await _readRows(file);
    final remaining = rows.where((row) => row[1] != transaction.id).toList();
    if (remaining.length == rows.length) return false;
    await _replaceRows(file, remaining);
    _indexRows(remaining);
    notifyListeners();
    return true;
  });
}
