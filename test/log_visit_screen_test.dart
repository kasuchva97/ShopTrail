import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_trail/data/visit.dart';
import 'package:shop_trail/screens/log_visit_screen.dart';
import 'package:shop_trail/theme.dart';

void main() {
  testWidgets('form requires a shop and outcome before saving', (tester) async {
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: shopTrailTheme,
        home: LogVisitScreen(
          onSave: (_, _, _) async {
            saves++;
          },
        ),
      ),
    );
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsOneWidget);
    expect(find.text('Choose an outcome'), findsOneWidget);
    expect(saves, 0);
  });

  testWidgets('failed local save retains the form and allows a retry', (
    tester,
  ) async {
    var attempts = 0;
    String? savedName;
    VisitOutcome? savedOutcome;
    await tester.pumpWidget(
      MaterialApp(
        theme: shopTrailTheme,
        home: LogVisitScreen(
          onSave: (name, outcome, note) async {
            attempts++;
            savedName = name;
            savedOutcome = outcome;
            throw StateError('Disk full');
          },
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Corner Shop');
    await tester.tap(find.byType(DropdownButtonFormField<VisitOutcome>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order taken').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(savedName, 'Corner Shop');
    expect(savedOutcome, VisitOutcome.orderTaken);
    expect(find.textContaining('Could not save on this phone'), findsOneWidget);
    expect(find.text('Corner Shop'), findsOneWidget);
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });
}
