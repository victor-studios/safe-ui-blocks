import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safe_ui_blocks/safe_ui_blocks.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Map<String, Object?> one(Map<String, Object?> block) => {
  'title': 'Example',
  'blocks': [block],
};

/// Pictures are drawn as a labelled box, so tests need no network.
Widget fakeImage(BuildContext context, String url, String alt) =>
    Text('image:$url:$alt');

List<Map<String, dynamic>> fixtures() =>
    ((jsonDecode(File('../../fixtures/cases.json').readAsStringSync())
                as Map<String, dynamic>)['cases']
            as List<dynamic>)
        .cast<Map<String, dynamic>>();

void main() {
  testWidgets('draws the title and every kind of block', (tester) async {
    final view = fixtures().firstWhere(
      (c) => c['name'] == 'every leaf block',
    )['view'];
    await tester.pumpWidget(
      host(BlocksView(view: view, imageBuilder: fakeImage)),
    );
    expect(tester.takeException(), isNull);
    for (final text in [
      'Every block',
      'Trail shoes',
      'Example Shop',
      'image:https://example.com/shoe.jpg:A grey trail shoe',
      'image:https://example.com/2.jpg:',
      'Weight',
      '280 g',
      '19.99 EUR',
      'example price',
      '4.5 (12)',
      'Waterproof',
      'Rinse after use',
      '27.5 cm',
      'Example data',
      '-1.5',
      'Example Shop · 46.05, 14.5',
      'Order delivered',
      '2.',
      'Steps today · 4200 / 10000',
      'Size guide',
      'Show other colours',
    ]) {
      expect(find.textContaining(text), findsWidgets, reason: text);
    }
    // Real headings are drawn above a table.
    expect(find.text('Size'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);
  });

  testWidgets('every accepted fixture draws without an error', (tester) async {
    for (final c in fixtures().where((c) => c['valid'] == true)) {
      await tester.pumpWidget(
        host(
          BlocksView(
            key: ValueKey(c['name']),
            view: c['view'],
            imageBuilder: fakeImage,
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '${c['name']}');
      expect(find.byType(Container), findsWidgets, reason: '${c['name']}');
    }
  });

  testWidgets('no refused fixture draws anything', (tester) async {
    for (final c in fixtures().where((c) => c['valid'] == false)) {
      await tester.pumpWidget(
        host(
          BlocksView(
            key: ValueKey(c['name']),
            view: c['view'],
            imageBuilder: fakeImage,
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '${c['name']}');
      expect(find.byType(Text), findsNothing, reason: '${c['name']}');
      expect(find.byType(FilledButton), findsNothing, reason: '${c['name']}');
    }
  });

  testWidgets('a refused view shows invalidBuilder with the reasons', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({'block': 'text', 'text': '<script>alert(1)</script>'}),
          invalidBuilder: (context, errors) => Text('refused: ${errors.first}'),
        ),
      ),
    );
    expect(
      find.text(
        'refused: blocks.0.text: Plain words only: no markup, scripts or links.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('alert'), findsNothing);
  });

  testWidgets('an action sends its words and nothing else', (tester) async {
    final asked = <String>[];
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({
            'block': 'action',
            'label': 'Show more',
            'ask': '  Show me more like this  ',
          }),
          onAction: asked.add,
        ),
      ),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Show more'));
    expect(asked, ['Show me more like this']);
  });

  testWidgets('an action with no handler is drawn disabled', (tester) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({'block': 'action', 'label': 'Show more', 'ask': 'More'}),
        ),
      ),
    );
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('a link hands its https address to onOpenLink', (tester) async {
    final opened = <String>[];
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({
            'block': 'link',
            'label': 'Size guide',
            'url': 'https://example.com/sizes',
          }),
          onOpenLink: opened.add,
        ),
      ),
    );
    await tester.tap(find.text('Size guide'));
    expect(opened, ['https://example.com/sizes']);
  });

  testWidgets('a link with no handler does nothing when tapped', (tester) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({
            'block': 'link',
            'label': 'Size guide',
            'url': 'https://example.com/sizes',
          }),
        ),
      ),
    );
    await tester.tap(find.text('Size guide'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('table headings that are field names are not drawn', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({
            'block': 'table',
            'columns': ['label', 'value'],
            'rows': [
              ['Weight', '280 g'],
            ],
          }),
        ),
      ),
    );
    expect(find.text('label'), findsNothing);
    expect(find.text('value'), findsNothing);
    expect(find.text('Weight'), findsOneWidget);
    expect(find.text('280 g'), findsOneWidget);
  });

  testWidgets('steps and ordered lists are numbered; plain lists are not', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: {
            'title': 'Example',
            'blocks': [
              {
                'block': 'list',
                'items': ['Alpha', 'Beta'],
              },
              {
                'block': 'steps',
                'steps': ['Gamma'],
              },
            ],
          },
        ),
      ),
    );
    expect(find.text('•'), findsNWidgets(2));
    expect(find.text('1.'), findsOneWidget);
  });

  testWidgets('a grid lays its cells out in columns', (tester) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({
            'block': 'grid',
            'columns': 2,
            'cells': [
              {'block': 'text', 'text': 'Left'},
              {'block': 'text', 'text': 'Right'},
              {'block': 'text', 'text': 'Below'},
            ],
          }),
        ),
      ),
    );
    final left = tester.getTopLeft(find.text('Left'));
    final right = tester.getTopLeft(find.text('Right'));
    final below = tester.getTopLeft(find.text('Below'));
    expect(right.dy, left.dy);
    expect(right.dx, greaterThan(left.dx));
    expect(below.dy, greaterThan(left.dy));
    expect(below.dx, left.dx);
  });

  testWidgets('the footer is drawn under the blocks', (tester) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({'block': 'text', 'text': 'Hello.'}),
          footer: const Text('Made by a model'),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Made by a model')).dy,
      greaterThan(tester.getTopLeft(find.text('Hello.')).dy),
    );
  });

  testWidgets('a new view is checked again when the widget is updated', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(BlocksView(view: one({'block': 'text', 'text': 'Hello.'}))),
    );
    expect(find.text('Hello.'), findsOneWidget);
    await tester.pumpWidget(
      host(BlocksView(view: one({'block': 'text', 'text': '<b>Hello.</b>'}))),
    );
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('a view changed in place is checked again, not drawn on trust', (
    tester,
  ) async {
    final view = one({'block': 'text', 'text': 'Hello.'});
    await tester.pumpWidget(host(BlocksView(view: view)));
    expect(find.text('Hello.'), findsOneWidget);
    // The same object, changed after it was checked once.
    ((view['blocks']! as List).first as Map)['text'] = '<b>Hello.</b>';
    await tester.pumpWidget(host(BlocksView(view: view)));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('a table row longer than the column list keeps its extra cells', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({
            'block': 'table',
            'columns': ['Size', 'Length'],
            'rows': [
              ['S', '10 cm', 'extra cell'],
            ],
          }),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('extra cell'), findsOneWidget);
  });

  testWidgets('colours come from the theme, or from the one you pass', (
    tester,
  ) async {
    const mine = BlocksTheme(
      panel: Color(0xFF101010),
      text: Color(0xFFFAFAFA),
      muted: Color(0xFFAAAAAA),
      divider: Color(0xFF333333),
      accent: Color(0xFF00AA88),
      accentSoft: Color(0xFF003322),
      onAccentSoft: Color(0xFFFFFFFF),
      link: Color(0xFF66CCFF),
      track: Color(0xFF222222),
    );
    await tester.pumpWidget(
      host(
        BlocksView(view: one({'block': 'text', 'text': 'Hello.'}), theme: mine),
      ),
    );
    expect(tester.widget<Text>(find.text('Hello.')).style?.color, mine.text);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: BlocksView(view: one({'block': 'text', 'text': 'Hello.'})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('Hello.')).style?.color,
      ThemeData.dark().colorScheme.onSurface,
    );
  });

  testWidgets('a picture that fails to load leaves no error behind', (
    tester,
  ) async {
    // The test binding answers every network request with HTTP 400.
    await tester.pumpWidget(
      host(
        BlocksView(
          view: one({'block': 'image', 'url': 'https://example.com/a.png'}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Example'), findsOneWidget);
  });

  group('line chart', () {
    Map<String, Object?> chart(String kind, List<num> values) => one({
      'block': 'chart',
      'kind': kind,
      'title': 'Example data',
      'points': [
        for (var i = 0; i < values.length; i++)
          {'label': 'P${i + 1}', 'value': values[i]},
      ],
    });

    final lineChart = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_LineChartPainter',
    );

    testWidgets('draws a line chart, and bars only for kind "bars"', (
      tester,
    ) async {
      await tester.pumpWidget(host(BlocksView(view: chart('line', [3, 5, 4]))));
      expect(tester.takeException(), isNull);
      expect(lineChart, findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.pumpWidget(host(BlocksView(view: chart('bars', [3, 5, 4]))));
      expect(tester.takeException(), isNull);
      expect(lineChart, findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(3));
    });

    testWidgets('draws one point, equal values and negative values', (
      tester,
    ) async {
      for (final values in [
        [7],
        [2, 2, 2],
        [-3, 1.5, -0.5, 4],
        [-4, -2, -9],
        [for (var i = 0; i < 60; i++) i % 7 - 3],
      ]) {
        await tester.pumpWidget(host(BlocksView(view: chart('line', values))));
        expect(tester.takeException(), isNull, reason: '$values');
        expect(lineChart, findsOneWidget, reason: '$values');
      }
    });

    testWidgets('shows the first and last labels and the lowest and highest '
        'values', (tester) async {
      await tester.pumpWidget(
        host(BlocksView(view: chart('line', [3, -1.5, 8, 2]))),
      );
      expect(find.text('P1'), findsOneWidget);
      expect(find.text('P4'), findsOneWidget);
      expect(find.text('P2'), findsNothing);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('-1.5'), findsOneWidget);
      expect(find.text('3'), findsNothing);
    });

    testWidgets('a screen reader gets the points as words', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          BlocksView(
            view: one({
              'block': 'chart',
              'kind': 'line',
              'points': [
                {'label': 'Mon', 'value': 3},
                {'label': 'Tue', 'value': -1.5},
              ],
            }),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Mon 3, Tue -1.5'), findsOneWidget);
      await tester.pumpWidget(host(BlocksView(view: chart('line', [1, 2]))));
      expect(find.bySemanticsLabel('Example data: P1 1, P2 2'), findsOneWidget);
      handle.dispose();
    });
  });

  group('priceBuilder', () {
    final price = one({'block': 'price', 'amount': 129900, 'currency': 'SEK'});

    testWidgets('is used when given, with the amount as it is in the view', (
      tester,
    ) async {
      final seen = <String>[];
      await tester.pumpWidget(
        host(
          BlocksView(
            view: price,
            priceBuilder: (amount, currency) {
              seen.add('$amount $currency');
              return '${majorAmount(amount, currency).toStringAsFixed(2)} kr';
            },
          ),
        ),
      );
      expect(seen, contains('129900 SEK'));
      expect(find.text('1299.00 kr'), findsOneWidget);
      expect(find.text('1299 SEK'), findsNothing);
    });

    testWidgets('leaves the default output unchanged when not given', (
      tester,
    ) async {
      await tester.pumpWidget(host(BlocksView(view: price)));
      expect(find.text('1299 SEK'), findsOneWidget);
      await tester.pumpWidget(
        host(
          BlocksView(
            view: one({'block': 'price', 'amount': 1999, 'currency': 'EUR'}),
          ),
        ),
      );
      expect(find.text('19.99 EUR'), findsOneWidget);
    });
  });

  const chart = [
    {'label': 'January', 'value': 1250.5},
    {'label': 'February', 'value': 9},
  ];
  final narrow = <Map<String, Object?>>[
    {'block': 'rating', 'value': 4.6, 'count': 1280},
    {'block': 'chart', 'kind': 'bars', 'points': chart},
    {'block': 'chart', 'kind': 'line', 'points': chart},
    {
      'block': 'timeline',
      'events': [
        {'when': 'Monday', 'what': 'Order sent'},
      ],
    },
  ];

  for (final columns in [2, 3, 4]) {
    testWidgets('blocks fit in a grid of $columns on a phone', (tester) async {
      tester.view.physicalSize = const Size(320, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final block in narrow) {
        final grid = {
          'block': 'grid',
          'columns': columns,
          'cells': [block, block],
        };
        await tester.pumpWidget(host(BlocksView(view: one(grid))));
        expect(
          tester.takeException(),
          isNull,
          reason: '${block['block']} ${block['kind'] ?? ''}',
        );
      }
    });
  }

  testWidgets('charts, ratings and timelines can be drawn in a dialog', (
    tester,
  ) async {
    for (final block in narrow) {
      await tester.pumpWidget(
        MaterialApp(
          home: AlertDialog(content: BlocksView(view: one(block))),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('every bar of a chart has the same room', (tester) async {
    await tester.pumpWidget(host(BlocksView(view: one(narrow[1]))));
    final widths = tester
        .widgetList(find.byType(LinearProgressIndicator))
        .map((w) => tester.getSize(find.byWidget(w)).width)
        .toSet();
    expect(widths, hasLength(1));
  });

  testWidgets('numbers in a chart are written as they are', (tester) async {
    for (final kind in ['bars', 'line']) {
      for (final (value, text) in [
        (1e20, '100000000000000000000'),
        (9007199254740994, '9007199254740994'),
        (-1e308, '-1e+308'),
        (1e308, '1e+308'),
        (0.1 + 0.2, '0.3'),
        (4.35 * 100, '435'),
        (1250.5, '1250.5'),
        (123456789012, '123456789012'),
        (9007199254740991, '9007199254740991'),
      ]) {
        final block = {
          'block': 'chart',
          'kind': kind,
          'points': [
            {'label': 'a', 'value': value},
            {'label': 'b', 'value': value is double && value > 1 ? -value : 0},
          ],
        };
        await tester.pumpWidget(host(BlocksView(view: one(block))));
        expect(tester.takeException(), isNull, reason: '$kind $value');
        expect(find.text(text), findsOneWidget, reason: '$kind $value');
      }
    }
  });
}
