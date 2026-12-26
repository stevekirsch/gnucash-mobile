import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gnucash_mobile/widgets/intro.dart';

void main() {
  testWidgets('intro offers account import', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Intro())));
    expect(find.text('Import'), findsOneWidget);
  });
}
