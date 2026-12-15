# safe_ui_blocks

The Flutter renderer of [safe-ui-blocks](https://github.com/victor-studios/safe-ui-blocks): draws a view (a title and a short list of blocks, sent as JSON by a language model or a server) with plain Material widgets. The view is checked before anything is drawn. No dependencies beyond Flutter. Not on pub.dev yet.

```dart
import 'dart:convert';
import 'package:safe_ui_blocks/safe_ui_blocks.dart';

BlocksView(
  view: jsonDecode(body),
  onAction: (ask) => chat.send(ask),           // the words of an action button
  onOpenLink: (url) => openInAppBrowser(url),  // always an https address
)
```

- A view that fails `validateView` is not drawn. Pass `invalidBuilder` to show something in its place.
- The widget does nothing by itself. Without `onAction` buttons are disabled; without `onOpenLink` links do nothing.
- Colours come from the app's `ColorScheme`; pass a `BlocksTheme` to set them yourself.
- Pictures use `Image.network`. Pass `imageBuilder` to use your own cache or a placeholder.
- Prices are written by `formatPrice` ("19.99 EUR"). Pass `priceBuilder` to write them yourself. It gets the amount as it is in the view, in the currency's minor unit, and the three-letter code; `majorAmount` turns the amount into the main unit (1999 EUR is 19.99, 500 JPY is 500). With the `intl` package in your app:

  ```dart
  BlocksView(
    view: view,
    priceBuilder: (amount, currency) => NumberFormat.simpleCurrency(name: currency).format(majorAmount(amount, currency)),
  )
  ```
- A `line` chart is drawn as a line with its first and last labels under it and its lowest and highest values at the side; a screen reader reads the points out as words. A `bars` chart is drawn as horizontal bars.
- `validateView(json)` returns the list of problems (empty when the view is sound). It follows the same rules as the Zod schema in the npm package and is tested against the same 144 cases.

Known limits of this version: a `line` chart has no axes or grid; a `map` block is a pin icon with its label and coordinates; without a `priceBuilder`, prices use the currency's minor unit (`formatPrice`) but no locale formatting.

Needs Dart 3.7 and Flutter 3.29 or later. Written against Flutter 3.41. The newest Flutter releases deprecate `package:flutter/material.dart` in favour of the separate `material_ui` package; this package still imports the former so that it keeps working on older releases, which shows up as a deprecation note in `flutter analyze` there. Test with `flutter test`. Licence: MIT.

## Example app

`example/` is a small app with a JSON editor on one side and the drawn view on the other. It starts with a view that holds every leaf block, lists the reasons when a view is refused, and has a light and dark mode switch. Run it in a browser:

```sh
cd example
flutter run -d chrome
```

See [example/README.md](example/README.md) for more.
