import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import 'format.dart';
import 'theme.dart';
import 'validate.dart';

/// Draws one picture. Use it to plug in your own cache or placeholder; the
/// address has already been checked to be https.
typedef BlockImageBuilder =
    Widget Function(BuildContext context, String url, String alt);

/// Writes a price block as text. [amount] is exactly as it is in the view, in
/// the currency's minor unit (1999 with EUR is 19.99 euros); [currency] is the
/// three-letter code. Use [majorAmount] to turn the amount into the main unit.
typedef BlockPriceBuilder = String Function(num amount, String currency);

/// Draws a safe-ui-blocks view: a title and its blocks.
///
/// [view] is the decoded JSON (`jsonDecode` of what the model or server
/// sent). It is checked with [validateView] first. A view that fails is not
/// drawn at all: [invalidBuilder] is shown in its place, or nothing.
///
/// The view cannot do anything by itself. An action block calls [onAction]
/// with words to send back as the person's own message; a link block calls
/// [onOpenLink] with an https address. Leave either one out and that block
/// is drawn but does nothing.
class BlocksView extends StatefulWidget {
  /// The decoded JSON of the view.
  final Object? view;

  /// Called with an action block's `ask` when its button is pressed.
  final void Function(String ask)? onAction;

  /// Called with a link block's https address when it is tapped. Opening it
  /// is up to you; the package opens nothing.
  final void Function(String url)? onOpenLink;

  /// Colours. Defaults to [BlocksTheme.of].
  final BlocksTheme? theme;

  /// Drawn under the last block, inside the panel.
  final Widget? footer;

  /// Shown in place of a view that fails validation, with the reasons.
  /// Defaults to drawing nothing.
  final Widget Function(BuildContext context, List<String> errors)?
  invalidBuilder;

  /// Draws pictures. Defaults to [Image.network] with rounded corners, and
  /// nothing at all when the picture fails to load.
  final BlockImageBuilder? imageBuilder;

  /// Writes prices, for example with your own locale formatting. Defaults to
  /// [formatPrice] ("19.99 EUR").
  final BlockPriceBuilder? priceBuilder;

  const BlocksView({
    super.key,
    required this.view,
    this.onAction,
    this.onOpenLink,
    this.theme,
    this.footer,
    this.invalidBuilder,
    this.imageBuilder,
    this.priceBuilder,
  });

  @override
  State<BlocksView> createState() => _BlocksViewState();
}

class _BlocksViewState extends State<BlocksView> {
  late List<String> _errors = validateView(widget.view);

  @override
  void didUpdateWidget(BlocksView old) {
    super.didUpdateWidget(old);
    // Always check again: the same object may have been changed in place, and
    // a view that was valid once is not trusted to still be.
    _errors = validateView(widget.view);
  }

  @override
  Widget build(BuildContext context) {
    if (_errors.isNotEmpty) {
      return widget.invalidBuilder?.call(context, List.unmodifiable(_errors)) ??
          const SizedBox.shrink();
    }
    return _Blocks(
      view: widget.view as Map,
      colors: widget.theme ?? BlocksTheme.of(context),
      onAction: widget.onAction,
      onOpenLink: widget.onOpenLink,
      footer: widget.footer,
      imageBuilder: widget.imageBuilder,
      priceBuilder: widget.priceBuilder,
    );
  }
}

class _Blocks extends StatelessWidget {
  final Map<Object?, Object?> view;
  final BlocksTheme colors;
  final void Function(String ask)? onAction;
  final void Function(String url)? onOpenLink;
  final Widget? footer;
  final BlockImageBuilder? imageBuilder;
  final BlockPriceBuilder? priceBuilder;

  const _Blocks({
    required this.view,
    required this.colors,
    this.onAction,
    this.onOpenLink,
    this.footer,
    this.imageBuilder,
    this.priceBuilder,
  });

  BlocksTheme get c => colors;
  TextStyle get _body => TextStyle(fontSize: 14, height: 1.4, color: c.text);
  TextStyle get _small =>
      TextStyle(fontSize: 12.5, height: 1.35, color: c.muted);

  static String _text(Object? value) => value is String ? value.trim() : '';
  static List<Map<Object?, Object?>> _maps(Object? value) => value is List
      ? value.whereType<Map<Object?, Object?>>().toList()
      : const [];
  static List<String> _strings(Object? value) => value is List
      ? value.whereType<String>().map((s) => s.trim()).toList()
      : const [];

  /// Whole numbers without a point, others with at most 12 digits that count,
  /// so 0.1 + 0.2 is "0.3". toInt() would cut a double beyond 64 bits.
  static String _number(num value) {
    if (value == 0) return '0';
    if (value % 1 == 0) return value.toStringAsFixed(0);
    final short = double.parse(value.toStringAsPrecision(12));
    return short % 1 == 0 ? short.toStringAsFixed(0) : '$short';
  }

  /// A column as wide as [width] asks, but never more than [share] of a narrow
  /// space such as a grid cell.
  static TableColumnWidth _upTo(TableColumnWidth width, double share) =>
      MinColumnWidth(width, FractionColumnWidth(share));

  @override
  Widget build(BuildContext context) {
    final blocks = view['blocks'];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              _text(view['title']),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: c.text,
              ),
            ),
          ),
          if (blocks is List)
            for (final b in blocks)
              if (b is Map<Object?, Object?>)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _block(context, b),
                ),
          if (footer != null)
            Padding(padding: const EdgeInsets.only(top: 6), child: footer),
        ],
      ),
    );
  }

  Widget _block(BuildContext context, Map<Object?, Object?> b) {
    switch (b['block']) {
      case 'heading':
        final sub = _text(b['sub']);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                _text(b['text']),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: c.text,
                ),
              ),
            ),
            if (sub.isNotEmpty) Text(sub, style: _small),
          ],
        );
      case 'image':
        return _picture(context, _text(b['url']), _text(b['alt']));
      case 'gallery':
        return SizedBox(
          height: 120,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final m in _maps(b['images']))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 160,
                    child: _picture(context, _text(m['url']), _text(m['alt'])),
                  ),
                ),
            ],
          ),
        );
      case 'text':
        return Text(_text(b['text']), style: _body);
      case 'facts':
        return Column(
          children: [
            for (final r in _maps(b['rows']))
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.divider)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(_text(r['label']), style: _small),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 6,
                      child: Text(
                        _text(r['value']),
                        textAlign: TextAlign.right,
                        style: _body.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case 'price':
        final amount = b['amount'];
        if (amount is! num) return const SizedBox.shrink();
        final note = _text(b['note']);
        return Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 8,
          children: [
            Text(
              (priceBuilder ?? formatPrice)(amount, _text(b['currency'])),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: c.text,
              ),
            ),
            if (note.isNotEmpty) Text(note, style: _small),
          ],
        );
      case 'rating':
        final value = b['value'];
        final v = value is num ? value.toDouble() : 0.0;
        final n = b['count'];
        final label = '${v.toStringAsFixed(1)}${n is num ? ' (${_number(n)})' : ''}';
        return Semantics(
          label: 'Rated $label out of 5',
          excludeSemantics: true,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(
                        v >= i - .25
                            ? Icons.star_rounded
                            : v >= i - .75
                            ? Icons.star_half_rounded
                            : Icons.star_border_rounded,
                        size: 18,
                        color: c.accent,
                      ),
                  ],
                ),
              ),
              Text(label, style: _small),
            ],
          ),
        );
      case 'chips':
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final t in _strings(b['items']))
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  t,
                  style: TextStyle(fontSize: 13, color: c.onAccentSoft),
                ),
              ),
          ],
        );
      case 'list':
      case 'steps':
        final steps = b['block'] == 'steps';
        final items = _strings(steps ? b['steps'] : b['items']);
        final ordered = steps || b['ordered'] == true;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text(ordered ? '${i + 1}.' : '•', style: _small),
                    ),
                    Expanded(child: Text(items[i], style: _body)),
                  ],
                ),
              ),
          ],
        );
      case 'table':
        final cols = _strings(b['columns']);
        final raw = b['rows'];
        final rows = raw is List
            ? raw.whereType<List<Object?>>().map(_strings).toList()
            : <List<String>>[];
        // A row may be longer than the column list; keep its extra cells.
        final width = rows.fold<int>(
          cols.length,
          (most, r) => r.length > most ? r.length : most,
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: [
              // Column names that are field names ("label", "value") are
              // not drawn; see headingsShown.
              if (headingsShown(cols))
                TableRow(
                  children: [
                    for (var i = 0; i < width; i++)
                      _cell(
                        i < cols.length ? cols[i] : '',
                        _small.copyWith(fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
              for (final r in rows)
                TableRow(
                  children: [
                    for (var i = 0; i < width; i++)
                      _cell(i < r.length ? r[i] : '', _body),
                  ],
                ),
            ],
          ),
        );
      case 'chart':
        return _chart(b);
      case 'map':
        return Row(
          children: [
            Icon(Icons.place_rounded, size: 18, color: c.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${_text(b['label'])} · ${b['lat']}, ${b['lng']}',
                style: _body,
              ),
            ),
          ],
        );
      case 'timeline':
        return Table(
          columnWidths: {0: _upTo(const FixedColumnWidth(84), .4)},
          children: [
            for (final e in _maps(b['events']))
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _text(e['when']),
                      style: _small.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_text(e['what']), style: _body),
                  ),
                ],
              ),
          ],
        );
      case 'progress':
        final of = b['of'];
        final value = b['value'];
        if (of is! num || value is! num) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_text(b['label'])} · ${_number(value)} / ${_number(of)}',
              style: _small,
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: of > 0 ? (value / of).clamp(0.0, 1.0).toDouble() : 0,
                minHeight: 6,
                color: c.accent,
                backgroundColor: c.track,
              ),
            ),
          ],
        );
      case 'link':
        final open = onOpenLink;
        final url = _text(b['url']);
        return Semantics(
          link: true,
          child: InkWell(
            onTap: open == null ? null : () => open(url),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                _text(b['label']),
                style: _body.copyWith(
                  color: c.link,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      case 'action':
        final reply = onAction;
        final ask = _text(b['ask']);
        return Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: reply == null ? null : () => reply(ask),
            child: Text(_text(b['label'])),
          ),
        );
      case 'grid':
        final cells = _maps(b['cells']);
        final columns = b['columns'];
        final n = (columns is num ? columns.toInt() : 2).clamp(1, 4);
        return LayoutBuilder(
          builder: (context, box) {
            final w = (box.maxWidth - 8 * (n - 1)) / n;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cell in cells)
                  SizedBox(width: w, child: _block(context, cell)),
              ],
            );
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _cell(String text, TextStyle style) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 4, 14, 4),
    child: Text(text, style: style),
  );

  Widget _picture(BuildContext context, String url, String alt) {
    // Checked again here, so a picture is never requested from an address
    // that is not https even if this method is reached some other way.
    if (!isSafeUrl(url)) return const SizedBox.shrink();
    final custom = imageBuilder;
    if (custom != null) return custom(context, url, alt);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        semanticLabel: alt.isEmpty ? null : alt,
        excludeFromSemantics: alt.isEmpty,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }

  /// A `bars` chart is drawn as horizontal bars, a `line` chart as a line.
  Widget _chart(Map<Object?, Object?> b) {
    final points = _maps(b['points']);
    final values = [
      for (final p in points)
        if (p['value'] case final num v) v.toDouble() else 0.0,
    ];
    if (values.isEmpty) return const SizedBox.shrink();
    if (b['kind'] == 'line') return _lineChart(b, points, values);
    final top = values.reduce((a, b) => a > b ? a : b);
    final low = values.reduce((a, b) => a < b ? a : b);
    final lo = low < 0 ? low : 0.0;
    // Halved first, so the largest doubles do not overflow to infinity.
    final span = (top > 0 ? top : 0) / 2 - lo / 2;
    final title = _text(b['title']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w600, color: c.text),
          ),
        // A table, so every bar has the same room and can be compared.
        Table(
          columnWidths: {
            0: _upTo(const FixedColumnWidth(70), .3),
            2: _upTo(const IntrinsicColumnWidth(), .4),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            for (var i = 0; i < points.length; i++)
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4, top: 4),
                    child: Text(
                      _text(points[i]['label']),
                      style: _small,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: span > 0
                            ? ((values[i] / 2 - lo / 2) / span)
                                  .clamp(0.02, 1.0)
                                  .toDouble()
                            : 0.02,
                        minHeight: 8,
                        color: c.accent,
                        backgroundColor: c.track,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8, top: 4),
                    child: _value(values[i]),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  /// A number beside a chart, made smaller where it does not fit.
  Widget _value(double value) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerEnd,
    child: Text(_number(value), style: _small),
  );

  /// The points as a line: x is the position in the list, y the value. The
  /// first and last labels are written under it, the lowest and highest values
  /// at the side. A screen reader gets the points as a list of words.
  Widget _lineChart(
    Map<Object?, Object?> b,
    List<Map<Object?, Object?>> points,
    List<double> values,
  ) {
    final title = _text(b['title']);
    final labels = [for (final p in points) _text(p['label'])];
    final top = values.reduce((a, b) => a > b ? a : b);
    final low = values.reduce((a, b) => a < b ? a : b);
    final spoken = [
      for (var i = 0; i < values.length; i++)
        '${labels[i]} ${_number(values[i])}',
    ].join(', ');
    const height = 120.0;
    return Semantics(
      label: title.isEmpty ? spoken : '$title: $spoken',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.w600, color: c.text),
            ),
          const SizedBox(height: 6),
          Table(
            columnWidths: {1: _upTo(const IntrinsicColumnWidth(), .4)},
            children: [
              TableRow(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: height,
                        child: CustomPaint(
                          painter: _LineChartPainter(
                            values: values,
                            line: c.accent,
                            baseline: c.divider,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: values.length == 1
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              labels.first,
                              style: _small,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (values.length > 1) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                labels.last,
                                style: _small,
                                textAlign: TextAlign.right,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  Container(
                    height: height,
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: top == low
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.spaceBetween,
                      children: [_value(top), if (top != low) _value(low)],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Paints a line chart. Equal values are drawn as a flat line in the middle,
/// one point as a dot, and a line that crosses zero over a zero baseline.
class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final Color line;
  final Color baseline;

  _LineChartPainter({
    required this.values,
    required this.line,
    required this.baseline,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    final top = values.reduce((a, b) => a > b ? a : b);
    final low = values.reduce((a, b) => a < b ? a : b);
    // Room for the stroke and the dot at the edges.
    const pad = 4.0;
    final h = size.height - 2 * pad;
    final w = size.width - 2 * pad;
    // Halved first, so the largest doubles do not overflow to infinity.
    final span = top / 2 - low / 2;
    double y(double v) =>
        span > 0 ? pad + (top / 2 - v / 2) / span * h : size.height / 2;
    double x(int i) =>
        values.length == 1 ? size.width / 2 : pad + i * w / (values.length - 1);

    if (low < 0 && top > 0) {
      canvas.drawLine(
        Offset(0, y(0)),
        Offset(size.width, y(0)),
        Paint()
          ..color = baseline
          ..strokeWidth = 1,
      );
    }
    if (values.length == 1) {
      canvas.drawCircle(Offset(x(0), y(values[0])), 4, Paint()..color = line);
      return;
    }
    final path = Path()..moveTo(x(0), y(values[0]));
    for (var i = 1; i < values.length; i++) {
      path.lineTo(x(i), y(values[i]));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LineChartPainter old) =>
      !listEquals(old.values, values) ||
      old.line != line ||
      old.baseline != baseline;
}
