import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:gnucash_mobile/providers/transactions.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../constants.dart';

class Export extends StatefulWidget {
  @override
  State<Export> createState() => _ExportState();
}

class _ExportState extends State<Export> {
  late final Future<String?> _csv;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _csv = context.read<TransactionsModel>().readTransactionsCsv();
  }

  Future<void> _export(String csv) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final date = DateFormat('yyyyMMdd').format(now);
      final timestamp = now.microsecondsSinceEpoch;
      final destination = await FilePicker.saveFile(
        fileName: '${date}_$timestamp.gnucash_transactions.csv',
        mimeType: 'text/csv',
        bytes: Uint8List.fromList(utf8.encode(csv)),
      );
      if (!mounted || destination == null) return;
      // Saving a file does not confirm import into GnuCash Desktop.
      // Leave all recorded transactions intact, even after a successful save.
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Error exporting!')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Export Transactions')),
      body: Center(
        child: FutureBuilder<String?>(
          future: _csv,
          builder: (context, snapshot) {
            final csv = snapshot.data;
            if (snapshot.connectionState != ConnectionState.done) {
              return const CircularProgressIndicator();
            }
            if (snapshot.hasError) {
              return const Text('Could not read transactions for export.');
            }
            if (csv == null) {
              return const Text('No transactions to export.');
            }
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 30),
                  child: Text(
                    'Choose where to save the CSV. Your recorded transactions '
                    'will remain on this device.',
                    textAlign: TextAlign.center,
                  ),
                ),
                TextButton(
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.all<Color>(
                      Constants.darkAccent,
                    ),
                  ),
                  onPressed: _saving ? null : () => _export(csv),
                  child: Text(
                    _saving ? 'Saving…' : 'Export',
                    style: TextStyle(color: Constants.lightPrimary),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
