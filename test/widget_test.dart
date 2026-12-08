import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_first_app/main.dart';

void main() {
  testWidgets('add expense sheet stays scrollable with the keyboard open', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FlipCashApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).resizeToAvoidBottomInset,
      isTrue,
    );
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('saves categorized expenses and deletes them on long press', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FlipCashApp());
    await tester.pumpAndSettle();

    expect(find.text('FlipCash'), findsOneWidget);
    expect(find.text('GH₵ 0.00'), findsOneWidget);

    await tester.tap(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Groceries');
    await tester.enterText(find.byType(TextFormField).at(1), '25.50');
    await tester.tap(find.byType(DropdownButtonFormField<ExpenseCategory>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Airtime').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Airtime'), findsOneWidget);
    expect(find.text('GH₵ 25.50'), findsNWidgets(2));

    await tester.pumpWidget(const FlipCashApp());
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Airtime'), findsOneWidget);
    expect(find.text('GH₵ 25.50'), findsNWidgets(2));

    await tester.longPress(find.text('Groceries'));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsNothing);
    expect(find.text('GH₵ 0.00'), findsOneWidget);

    await tester.pumpWidget(const FlipCashApp());
    await tester.pumpAndSettle();
    expect(find.text('No expenses yet'), findsOneWidget);
  });
}
