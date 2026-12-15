# safe_ui_blocks example

A small app that shows what the `safe_ui_blocks` package draws. The left side (the top, on a narrow screen) holds a view as JSON; the right side draws it with `BlocksView`. Edit the JSON and the view is checked and drawn again as you type. A view that does not parse or is refused is not drawn; the reasons from `validateView` are listed in its place.

It starts with the "every leaf block" view from `fixtures/cases.json`. All of its content is made up, and its pictures point at `example.com`, where there are no such pictures, so they are left out when drawn.

Action buttons and links do nothing here except show their words or address in a snack bar. The app opens no links and makes no requests other than loading the pictures in the view. The switch in the top bar changes between light and dark mode; the view's colours follow the theme.

## Run it

Needs Flutter 3.29 or later.

```sh
cd example
flutter pub get
flutter run -d chrome
```

Only the web platform folder is included. To run it on a phone or desktop, add that platform first, for example `flutter create --platforms=android,ios .`, then `flutter run`.

## Test it

```sh
flutter analyze
flutter test
```
