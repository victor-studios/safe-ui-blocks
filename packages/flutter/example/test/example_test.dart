import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safe_ui_blocks/safe_ui_blocks.dart';
import 'package:safe_ui_blocks_example/main.dart';

void main() {
  testWidgets('draws the starting view', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    expect(find.byType(BlocksView), findsOneWidget);
    expect(find.text('Every block'), findsOneWidget);
  });

  testWidgets('shows the reasons when a view is refused', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.enterText(find.byType(TextField), '{"title": "Hi"}');
    await tester.pump();
    expect(find.text('Every block'), findsNothing);
    expect(find.text('This view is refused:'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '{');
    await tester.pump();
    expect(find.textContaining('Not JSON'), findsOneWidget);
  });

  testWidgets('an action shows its words and sends nothing', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    final button = find.widgetWithText(FilledButton, 'Show other colours');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(
      find.text('Would send: Show me this shoe in other colours'),
      findsOneWidget,
    );
  });

  testWidgets('the switch turns on dark mode', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Every block'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
