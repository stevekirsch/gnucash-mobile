import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:gnucash_mobile/constants.dart';
import 'package:gnucash_mobile/providers/accounts.dart';
import 'package:provider/provider.dart';

class Intro extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.all<Color>(Constants.darkAccent),
        ),
        onPressed: () async {
          try {
            final file = await FilePicker.pickFile(
              type: FileType.custom,
              allowedExtensions: ['csv'],
            );
            if (file == null || !context.mounted) return;
            final contents = utf8.decode(await file.readAsBytes());
            if (!context.mounted) return;
            await Provider.of<AccountsModel>(
              context,
              listen: false,
            ).addAll(contents);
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
        child: Text("Import", style: TextStyle(color: Constants.lightPrimary)),
      ),
    );
  }
}
