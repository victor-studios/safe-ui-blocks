import 'dart:convert';

/// The most blocks one view may hold at the top level.
const viewMaxBlocks = 30;

/// The most characters one view may take as JSON.
const viewMaxChars = 30000;

/// Every value `block` can take.
const blockTypes = <String>[
  'heading', 'image', 'gallery', 'text', 'facts', 'price', 'rating', 'chips', //
  'list', 'table', 'chart', 'map', 'timeline', 'steps', 'progress', 'link',
  'action', 'grid',
];

// The same expression as in packages/schema/src/index.ts. Keep the two alike;
// fixtures/cases.json is run against both.
final _unsafe = RegExp(
  r'<\s*/?\s*[a-z!]|\b(?:javascript|vbscript):|\b(?:data|file):(?=\S)|\bhttps?://',
  caseSensitive: false,
);
final _httpsShape = RegExp(r'^https://(?!/)[^\s\\]+$', caseSensitive: false);
final _authority = RegExp(r'^https://([^/?#]*)', caseSensitive: false);
final _currency = RegExp(r'^[A-Z]{3}$');

/// True when a text field would be refused for holding markup, a script
/// scheme or a web address.
bool isUnsafeText(String text) => _unsafe.hasMatch(text);

/// True for an https address written out in full, with no user name or
/// password, at most 600 characters.
bool isSafeUrl(String url) {
  if (url.length > 600 || !_httpsShape.hasMatch(url)) return false;
  for (final code in url.codeUnits) {
    if (code < 0x20 || code == 0x7f) return false;
  }
  final parsed = Uri.tryParse(url);
  if (parsed == null) return false;
  return parsed.scheme == 'https' &&
      parsed.host.isNotEmpty &&
      parsed.userInfo.isEmpty &&
      _hostAndPortAreSound(url);
}

/// Dart's [Uri] accepts hosts and ports that browsers and Node refuse
/// (`ex<ample.com`, `256.256.256.256`, `:99999`). Refuse them here, so a view
/// that passes this check passes the TypeScript one too.
bool _hostAndPortAreSound(String url) {
  final authority = _authority.firstMatch(url)?.group(1);
  if (authority == null || authority.isEmpty) return false;
  final String host;
  final String port;
  if (authority.startsWith('[')) {
    final end = authority.indexOf(']');
    if (end == -1) return false;
    host = authority.substring(0, end + 1);
    port = authority.substring(end + 1);
    // An IPv6 zone (`%25eth0`) means nothing outside one machine.
    if (host.contains('%')) return false;
  } else {
    final colon = authority.lastIndexOf(':');
    host = colon == -1 ? authority : authority.substring(0, colon);
    port = colon == -1 ? '' : authority.substring(colon);
  }
  if (port.isNotEmpty) {
    if (!RegExp(r'^:\d*$').hasMatch(port)) return false;
    final digits = port.substring(1);
    if (digits.isNotEmpty && (digits.length > 5 || int.parse(digits) > 65535)) {
      return false;
    }
  }
  if (host.startsWith('[')) return true;
  String decoded;
  try {
    // Decode only the %XX runs: decodeComponent refuses raw non-ASCII text.
    decoded = host.replaceAllMapped(
      RegExp(r'(?:%[0-9a-fA-F]{2})+'),
      (m) => Uri.decodeComponent(m[0]!),
    );
  } catch (_) {
    return false;
  }
  if (decoded.isEmpty ||
      RegExp(r'[<>^|%\u0000-\u0020\u007f]').hasMatch(decoded)) {
    return false;
  }
  return _ipv4LooksValid(decoded);
}

/// A host whose last label is a number must be a valid IPv4 address, as in
/// the WHATWG URL standard: `1.2.3` and `0x7f.1` pass, `256.256.256.256` and
/// `1.2.3.4.5` do not.
bool _ipv4LooksValid(String host) {
  final labels = (host.endsWith('.') ? host.substring(0, host.length - 1) : host)
      .split('.');
  int? number(String label) {
    if (RegExp(r'^0[xX][0-9a-fA-F]*$').hasMatch(label)) {
      return label.length == 2 ? 0 : int.tryParse(label.substring(2), radix: 16);
    }
    if (RegExp(r'^\d+$').hasMatch(label)) {
      if (label.length > 1 && label.startsWith('0')) {
        return int.tryParse(label, radix: 8);
      }
      return int.tryParse(label);
    }
    return null;
  }

  if (number(labels.last) == null) return true;
  if (labels.length > 4 || labels.any((l) => l.isEmpty)) return false;
  final numbers = labels.map(number).toList();
  if (numbers.any((n) => n == null)) return false;
  for (var i = 0; i < numbers.length - 1; i++) {
    if (numbers[i]! > 255) return false;
  }
  final limit = BigInt.from(256).pow(5 - numbers.length);
  return BigInt.from(numbers.last!) < limit;
}

/// Checks a decoded JSON value against the safe-ui-blocks rules. Returns one
/// sentence per problem, each starting with where it is; an empty list means
/// the view may be drawn. Never throws.
///
/// This is the same set of rules as the Zod schema in the npm package
/// `@victor-studios/safe-ui-blocks`. A view that passes one passes the other.
List<String> validateView(Object? view) {
  final v = _Validator();
  try {
    v.view(view);
  } catch (_) {
    v.errors.add('view: Could not be read.');
  }
  return v.errors;
}

class _Validator {
  final errors = <String>[];

  void _err(String path, String message) =>
      errors.add('${path.isEmpty ? 'view' : path}: $message');

  String _at(String path, Object key) => path.isEmpty ? '$key' : '$path.$key';

  /// An object with exactly the allowed keys. Returns null (and records why)
  /// when [value] is not one.
  Map<String, Object?>? _object(
    Object? value,
    String path, {
    required Set<String> required,
    Set<String> optional = const {},
  }) {
    if (value is! Map) {
      _err(path, 'Expected an object.');
      return null;
    }
    final out = <String, Object?>{};
    var sound = true;
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String ||
          !(required.contains(key) || optional.contains(key))) {
        _err(path, 'Unknown key "$key".');
        sound = false;
      } else {
        out[key] = entry.value;
      }
    }
    for (final key in required) {
      if (!value.containsKey(key)) {
        _err(_at(path, key), 'Missing.');
        sound = false;
      }
    }
    return sound ? out : null;
  }

  void _plain(Object? value, String path, int max) {
    if (value is! String) return _err(path, 'Expected text.');
    final text = value.trim();
    if (text.isEmpty) return _err(path, 'Must not be empty.');
    if (text.length > max) {
      return _err(path, 'At most $max characters.');
    }
    if (isUnsafeText(text)) {
      _err(path, 'Plain words only: no markup, scripts or links.');
    }
  }

  void _optionalPlain(Map<String, Object?> o, String key, String path, int max) {
    if (o.containsKey(key)) _plain(o[key], _at(path, key), max);
  }

  void _https(Object? value, String path) {
    if (value is! String || !isSafeUrl(value.trim())) {
      _err(path, 'Only https addresses.');
    }
  }

  void _number(
    Object? value,
    String path, {
    double? min,
    double? max,
    bool integer = false,
    bool aboveZero = false,
  }) {
    if (value is! num || !value.isFinite) {
      return _err(path, 'Expected a number.');
    }
    if (integer && value != value.roundToDouble()) {
      return _err(path, 'Expected a whole number.');
    }
    if (aboveZero && value <= 0) return _err(path, 'Must be above zero.');
    if (min != null && value < min) return _err(path, 'At least $min.');
    if (max != null && value > max) return _err(path, 'At most $max.');
  }

  /// A list with a size between [min] and [max]; null when it is not.
  List<Object?>? _list(Object? value, String path, int min, int max) {
    if (value is! List) {
      _err(path, 'Expected a list.');
      return null;
    }
    if (value.length < min || value.length > max) {
      _err(path, 'Expected $min to $max items.');
      return null;
    }
    return value;
  }

  void _plainList(Object? value, String path, int min, int max, int chars) {
    final list = _list(value, path, min, max);
    if (list == null) return;
    for (var i = 0; i < list.length; i++) {
      _plain(list[i], _at(path, i), chars);
    }
  }

  void view(Object? value) {
    final o = _object(value, '', required: {'title', 'blocks'});
    if (o == null) return;
    _plain(o['title'], 'title', 80);
    final blocks = _list(o['blocks'], 'blocks', 1, viewMaxBlocks);
    if (blocks != null) {
      for (var i = 0; i < blocks.length; i++) {
        _block(blocks[i], 'blocks.$i', inGrid: false);
      }
    }
    if (errors.isNotEmpty) return;
    String encoded;
    try {
      encoded = jsonEncode(value);
    } catch (_) {
      return _err('', 'Not JSON data.');
    }
    if (encoded.length > viewMaxChars) _err('', 'This view is too large.');
  }

  void _block(Object? value, String path, {required bool inGrid}) {
    if (value is! Map) return _err(path, 'Expected an object.');
    final type = value['block'];
    Map<String, Object?>? shape(Set<String> required, [Set<String> optional = const {}]) =>
        _object(value, path, required: {'block', ...required}, optional: optional);
    switch (type) {
      case 'heading':
        final o = shape({'text'}, {'sub'});
        if (o == null) return;
        _plain(o['text'], _at(path, 'text'), 80);
        _optionalPlain(o, 'sub', path, 80);
      case 'image':
        final o = shape({'url'}, {'alt'});
        if (o == null) return;
        _https(o['url'], _at(path, 'url'));
        _optionalPlain(o, 'alt', path, 80);
      case 'gallery':
        final o = shape({'images'});
        if (o == null) return;
        final images = _list(o['images'], _at(path, 'images'), 1, 12);
        if (images == null) return;
        for (var i = 0; i < images.length; i++) {
          final at = '$path.images.$i';
          final image = _object(images[i], at, required: {'url'}, optional: {'alt'});
          if (image == null) continue;
          _https(image['url'], _at(at, 'url'));
          _optionalPlain(image, 'alt', at, 80);
        }
      case 'text':
        final o = shape({'text'});
        if (o == null) return;
        _plain(o['text'], _at(path, 'text'), 1200);
      case 'facts':
        final o = shape({'rows'});
        if (o == null) return;
        final rows = _list(o['rows'], _at(path, 'rows'), 1, 20);
        if (rows == null) return;
        for (var i = 0; i < rows.length; i++) {
          final at = '$path.rows.$i';
          final row = _object(rows[i], at, required: {'label', 'value'});
          if (row == null) continue;
          _plain(row['label'], _at(at, 'label'), 80);
          _plain(row['value'], _at(at, 'value'), 200);
        }
      case 'price':
        final o = shape({'amount', 'currency'}, {'note'});
        if (o == null) return;
        _number(o['amount'], _at(path, 'amount'), min: 0, max: 1e12, integer: true);
        final currency = o['currency'];
        if (currency is! String || !_currency.hasMatch(currency)) {
          _err(_at(path, 'currency'), 'Expected a three-letter currency code in capitals.');
        }
        _optionalPlain(o, 'note', path, 80);
      case 'rating':
        final o = shape({'value'}, {'count'});
        if (o == null) return;
        _number(o['value'], _at(path, 'value'), min: 0, max: 5);
        if (o.containsKey('count')) {
          _number(o['count'], _at(path, 'count'), min: 0, max: 1e8, integer: true);
        }
      case 'chips':
        final o = shape({'items'});
        if (o == null) return;
        _plainList(o['items'], _at(path, 'items'), 1, 20, 80);
      case 'list':
        final o = shape({'items'}, {'ordered'});
        if (o == null) return;
        _plainList(o['items'], _at(path, 'items'), 1, 30, 200);
        if (o.containsKey('ordered') && o['ordered'] is! bool) {
          _err(_at(path, 'ordered'), 'Expected true or false.');
        }
      case 'table':
        final o = shape({'columns', 'rows'});
        if (o == null) return;
        _plainList(o['columns'], _at(path, 'columns'), 1, 6, 80);
        final rows = _list(o['rows'], _at(path, 'rows'), 1, 40);
        if (rows == null) return;
        for (var i = 0; i < rows.length; i++) {
          _plainList(rows[i], '$path.rows.$i', 0, 6, 200);
        }
      case 'chart':
        final o = shape({'kind', 'points'}, {'title'});
        if (o == null) return;
        if (o['kind'] != 'bars' && o['kind'] != 'line') {
          _err(_at(path, 'kind'), 'Expected "bars" or "line".');
        }
        _optionalPlain(o, 'title', path, 80);
        final points = _list(o['points'], _at(path, 'points'), 1, 60);
        if (points == null) return;
        for (var i = 0; i < points.length; i++) {
          final at = '$path.points.$i';
          final point = _object(points[i], at, required: {'label', 'value'});
          if (point == null) continue;
          _plain(point['label'], _at(at, 'label'), 80);
          _number(point['value'], _at(at, 'value'));
        }
      case 'map':
        final o = shape({'label', 'lat', 'lng'});
        if (o == null) return;
        _plain(o['label'], _at(path, 'label'), 80);
        _number(o['lat'], _at(path, 'lat'), min: -90, max: 90);
        _number(o['lng'], _at(path, 'lng'), min: -180, max: 180);
      case 'timeline':
        final o = shape({'events'});
        if (o == null) return;
        final events = _list(o['events'], _at(path, 'events'), 1, 30);
        if (events == null) return;
        for (var i = 0; i < events.length; i++) {
          final at = '$path.events.$i';
          final event = _object(events[i], at, required: {'when', 'what'});
          if (event == null) continue;
          _plain(event['when'], _at(at, 'when'), 80);
          _plain(event['what'], _at(at, 'what'), 200);
        }
      case 'steps':
        final o = shape({'steps'});
        if (o == null) return;
        _plainList(o['steps'], _at(path, 'steps'), 1, 30, 200);
      case 'progress':
        final o = shape({'label', 'value', 'of'});
        if (o == null) return;
        _plain(o['label'], _at(path, 'label'), 80);
        _number(o['value'], _at(path, 'value'), min: 0, max: 1e6);
        _number(o['of'], _at(path, 'of'), max: 1e6, aboveZero: true);
      case 'link':
        final o = shape({'label', 'url'});
        if (o == null) return;
        _plain(o['label'], _at(path, 'label'), 80);
        _https(o['url'], _at(path, 'url'));
      case 'action':
        final o = shape({'label', 'ask'});
        if (o == null) return;
        _plain(o['label'], _at(path, 'label'), 80);
        _plain(o['ask'], _at(path, 'ask'), 300);
      case 'grid':
        if (inGrid) return _err(path, 'A grid cannot hold a grid.');
        final o = shape({'cells'}, {'columns'});
        if (o == null) return;
        if (o.containsKey('columns')) {
          _number(o['columns'], _at(path, 'columns'), min: 1, max: 4, integer: true);
        }
        final cells = _list(o['cells'], _at(path, 'cells'), 1, 12);
        if (cells == null) return;
        for (var i = 0; i < cells.length; i++) {
          _block(cells[i], '$path.cells.$i', inGrid: true);
        }
      default:
        _err(_at(path, 'block'), 'Unknown block.');
    }
  }
}

/// Whether a table's column names are real headings a person should see. A
/// model that turns data into a table often names the columns after its
/// fields ("label", "value", "unit_price", "col1"); those are not drawn.
bool headingsShown(List<String> columns) {
  const fieldWords = {
    'label', 'value', 'key', 'field', 'name', 'title', 'detail', 'details', //
    'text', 'item', 'data', 'info', 'type', 'description', 'content', 'val',
    'k', 'v',
  };
  if (columns.isEmpty) return false;
  return !columns.every((column) {
    final c = column.trim();
    return c.isEmpty ||
        fieldWords.contains(c.toLowerCase()) ||
        RegExp(r'^[a-z]+(?:_[a-z0-9]+)+$').hasMatch(c) ||
        RegExp(r'^[a-z]+[A-Z][A-Za-z0-9]*$').hasMatch(c) ||
        RegExp(r'^(?:col|column|field)_?\d+$', caseSensitive: false).hasMatch(c);
  });
}
