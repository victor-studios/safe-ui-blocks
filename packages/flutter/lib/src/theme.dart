import 'package:flutter/material.dart';

/// The colours a view is drawn with. By default they come from the app's
/// [ColorScheme], so a view follows light and dark mode with no setup.
@immutable
class BlocksTheme {
  /// Background of the whole view.
  final Color panel;

  /// Main text.
  final Color text;

  /// Secondary text: labels, sub-headings, notes.
  final Color muted;

  /// Lines between fact rows.
  final Color divider;

  /// Stars, bars, the map pin.
  final Color accent;

  /// Background of chips.
  final Color accentSoft;

  /// Text of chips.
  final Color onAccentSoft;

  /// Link text.
  final Color link;

  /// The unfilled part of a progress bar or a chart bar.
  final Color track;

  const BlocksTheme({
    required this.panel,
    required this.text,
    required this.muted,
    required this.divider,
    required this.accent,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.link,
    required this.track,
  });

  /// Colours taken from the nearest [Theme].
  factory BlocksTheme.of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocksTheme(
      panel: scheme.surfaceContainerLow,
      text: scheme.onSurface,
      muted: scheme.onSurfaceVariant,
      divider: scheme.outlineVariant,
      accent: scheme.primary,
      accentSoft: scheme.primaryContainer,
      onAccentSoft: scheme.onPrimaryContainer,
      link: scheme.primary,
      track: scheme.surfaceContainerHighest,
    );
  }
}
