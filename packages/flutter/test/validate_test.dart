import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:safe_ui_blocks/safe_ui_blocks.dart';

void main() {
  // The same file the TypeScript schema is tested against.
  final file = File('../../fixtures/cases.json');
  final cases =
      ((jsonDecode(file.readAsStringSync()) as Map<String, dynamic>)['cases']
              as List<dynamic>)
          .cast<Map<String, dynamic>>();

  test('fixtures: there are plenty of both kinds', () {
    expect(cases.where((c) => c['valid'] == true).length, greaterThan(19));
    expect(cases.where((c) => c['valid'] == false).length, greaterThan(99));
  });

  for (final c in cases) {
    final valid = c['valid'] as bool;
    test('fixtures: ${valid ? 'accepts' : 'refuses'} ${c['name']}', () {
      final errors = validateView(c['view']);
      expect(errors.isEmpty, valid, reason: errors.join('; '));
      for (final line in errors) {
        expect(line, matches(RegExp(r'^[\w.]+: .')));
      }
    });
  }

  test('validateView: says where each problem is', () {
    final errors = validateView({
      'title': 'Example',
      'blocks': [
        {'block': 'text', 'text': 'fine'},
        {'block': 'image', 'url': 'http://example.com/a.png'},
      ],
    });
    expect(errors, ['blocks.1.url: Only https addresses.']);
    expect(
      validateView({
        'title': '<b>Example</b>',
        'blocks': [
          {'block': 'text', 'text': 'fine'},
        ],
      }),
      ['title: Plain words only: no markup, scripts or links.'],
    );
  });

  test('validateView: never throws, whatever it is given', () {
    final loop = <String, Object?>{'title': 'Example'};
    loop['blocks'] = [loop];
    for (final input in <Object?>[
      null,
      0,
      double.nan,
      '',
      <Object?>[],
      <String, Object?>{},
      {1: 2},
      DateTime(2026),
      loop,
      {
        'title': 'Example',
        'blocks': [
          {'block': 'chart', 'kind': 'bars', 'points': [{'label': 'A', 'value': double.infinity}]},
        ],
      },
      {
        'title': 'Example',
        'blocks': [
          {'block': 'text', 'text': DateTime(2026)},
        ],
      },
    ]) {
      expect(validateView(input), isNotEmpty, reason: '$input');
    }
  });

  test('validateView: whole numbers may arrive as doubles', () {
    expect(
      validateView({
        'title': 'Example',
        'blocks': [
          {'block': 'price', 'amount': 1999.0, 'currency': 'EUR'},
          {'block': 'grid', 'columns': 2.0, 'cells': [{'block': 'text', 'text': 'One'}]},
        ],
      }),
      isEmpty,
    );
  });

  test('limits and block names match the schema package', () {
    expect(viewMaxBlocks, 30);
    expect(viewMaxChars, 30000);
    expect(blockTypes.length, 18);
    expect(blockTypes.toSet().length, 18);
  });

  test('isSafeUrl: https only, written out in full, no credentials', () {
    for (final url in ['https://example.com', 'https://example.com/a?b=c#d', 'https://sub.example.co.uk:8443/', 'HTTPS://EXAMPLE.COM/', 'https://example.com:65535/', 'https://203.0.113.7/a', 'https://exämple.com/', 'https://0x7f.1/']) {
      expect(isSafeUrl(url), isTrue, reason: url);
    }
    for (final url in ['', 'example.com', 'http://example.com', 'https://', 'https:/example.com', 'https:example.com', '//example.com', 'https://user@example.com', 'https://a:b@example.com', 'https://example.com/a b', 'https://exa\tmple.com', 'https://example.com/\u0000', 'https://example.com/\u007f', r'https://example.com\a', 'https:///example.com', 'https://example.com:65536', 'https://ex<ample.com', 'https://ex^ample.com', 'https://ex%ample.com', 'https://256.256.256.256', 'https://1.2.3.4.5', 'https://[fe80::1%25eth0]', ' https://example.com', 'javascript:alert(1)', 'https://example.com/${'a' * 600}']) {
      expect(isSafeUrl(url), isFalse, reason: url);
    }
  });

  test('isUnsafeText: markup, script schemes and addresses, but not ordinary prose', () {
    for (final text in ['<b>', '</p>', '<!doctype html>', '< img', 'javascript:x', 'JAVASCRIPT:x', 'javascript: x', 'vbscript:x', 'data:text/html', 'file:///x', 'go to http://example.com', 'https://example.com']) {
      expect(isUnsafeText(text), isTrue, reason: text);
    }
    for (final text in ['Hello.', '5 < 10', 'a > b', 'x <3', 'Data: 12 rows', 'File: report', 'the data: section', 'metadata:yes', 'Tom & Jerry', 'https is a protocol', '50% off', '{braces} [and] (parens)', 'back`tick']) {
      expect(isUnsafeText(text), isFalse, reason: text);
    }
  });

  test('headingsShown: hides column names that are field names', () {
    expect(headingsShown(['Size', 'Length']), isTrue);
    expect(headingsShown(['Name', 'Price in EUR']), isTrue);
    expect(headingsShown(['label', 'value']), isFalse);
    expect(headingsShown(['Label', ' VALUE ']), isFalse);
    expect(headingsShown(['unit_price', 'createdAt', 'col1', 'Column_2', 'field3']), isFalse);
    expect(headingsShown([]), isFalse);
    expect(headingsShown(['', ' ']), isFalse);
  });

  test('formatPrice: uses the minor unit of the currency', () {
    expect(formatPrice(1999, 'EUR'), '19.99 EUR');
    expect(formatPrice(1900, 'EUR'), '19 EUR');
    expect(formatPrice(5, 'USD'), '0.05 USD');
    expect(formatPrice(0, 'USD'), '0 USD');
    expect(formatPrice(500, 'JPY'), '500 JPY');
    expect(formatPrice(1500, 'KWD'), '1.500 KWD');
    expect(formatPrice(2000, 'KWD'), '2 KWD');
    expect(formatPrice(1999.0, 'EUR'), '19.99 EUR');
    expect(minorUnitDigits('EUR'), 2);
    expect(minorUnitDigits('JPY'), 0);
    expect(minorUnitDigits('BHD'), 3);
  });

  test('majorAmount: turns the minor unit into the main unit', () {
    expect(majorAmount(1999, 'EUR'), 19.99);
    expect(majorAmount(1900, 'EUR'), 19.0);
    expect(majorAmount(500, 'JPY'), 500.0);
    expect(majorAmount(1500, 'KWD'), 1.5);
    expect(majorAmount(1234, 'BHD'), 1.234);
    expect(majorAmount(0, 'USD'), 0.0);
  });
}
