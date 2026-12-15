import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:safe_ui_blocks/safe_ui_blocks.dart';

import 'starting_view.dart';

void main() => runApp(const ExampleApp());

/// Edit a view as JSON and see it drawn by [BlocksView].
class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  ThemeMode _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    final dark = _mode == ThemeMode.dark;
    return MaterialApp(
      title: 'safe_ui_blocks example',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      themeMode: _mode,
      home: EditorPage(
        dark: dark,
        onDarkChanged: (on) =>
            setState(() => _mode = on ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class EditorPage extends StatefulWidget {
  final bool dark;
  final ValueChanged<bool> onDarkChanged;

  const EditorPage({
    super.key,
    required this.dark,
    required this.onDarkChanged,
  });

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final _json = TextEditingController(text: startingView.trim());

  @override
  void dispose() {
    _json.dispose();
    super.dispose();
  }

  void _show(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('safe_ui_blocks'),
        actions: [
          const Icon(Icons.dark_mode_outlined),
          Switch(value: widget.dark, onChanged: widget.onDarkChanged),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final editor = _editor(context);
          final preview = SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: _preview(context),
          );
          if (box.maxWidth >= 720) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: editor),
                const VerticalDivider(width: 1),
                Expanded(child: preview),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: box.maxHeight * 0.4, child: editor),
              const Divider(height: 1),
              Expanded(child: preview),
            ],
          );
        },
      ),
    );
  }

  Widget _editor(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: TextField(
      controller: _json,
      onChanged: (_) => setState(() {}),
      maxLines: null,
      expands: true,
      textAlignVertical: TextAlignVertical.top,
      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
      decoration: const InputDecoration(
        labelText: 'View as JSON',
        alignLabelWithHint: true,
        border: OutlineInputBorder(),
      ),
    ),
  );

  Widget _preview(BuildContext context) {
    final Object? view;
    try {
      view = jsonDecode(_json.text);
    } on FormatException catch (e) {
      return _errors(context, ['Not JSON: ${e.message}']);
    }
    return BlocksView(
      view: view,
      // An action sends words back as the person's next message. Here they
      // are only shown.
      onAction: (ask) => _show(context, 'Would send: $ask'),
      // The example opens nothing; it only shows the address.
      onOpenLink: (url) => _show(context, 'Would open: $url'),
      invalidBuilder: (context, errors) => _errors(context, errors),
    );
  }

  Widget _errors(BuildContext context, List<String> errors) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'This view is refused:',
          style: TextStyle(fontWeight: FontWeight.w700, color: scheme.error),
        ),
        const SizedBox(height: 8),
        for (final e in errors) Text(e, style: TextStyle(color: scheme.error)),
      ],
    );
  }
}
