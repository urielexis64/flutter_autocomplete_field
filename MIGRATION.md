# Migrating to flutter_autocomplete 0.1.0

This guide upgrades an app from `flutter_autocomplete` 0.0.x to 0.1.0. [BREAKING_CHANGES.md](BREAKING_CHANGES.md) explains what changed and why.

Version 0.1.0 needs two things from your app:

- Flutter 3.50.0 or later, which ships Dart 3.14.0 or later.
- Material widgets from [`material_ui`](https://pub.dev/packages/material_ui) instead of the deprecated `package:flutter/material.dart`, both in the files that build fields and in the app shell above them.

If your app can't do both yet, [stay on 0.0.13](#staying-on-0013).

## 1. Upgrade Flutter

```bash
flutter upgrade
flutter --version
```

The output must show Flutter 3.50.0 or later. With FVM, run `fvm use 3.50.2` (or a later version) and prefix the Flutter and Dart commands in this guide with `fvm`.

## 2. Move your app to material_ui

From your app's root, run the fix that ships with Flutter 3.50:

```bash
dart fix --apply --code=migrate_design_widgets
```

It replaces `package:flutter/material.dart` imports with `package:material_ui/material_ui.dart` and adds `material_ui` to `pubspec.yaml`. Then review the result:

- The fix adds `material_ui: any`. Replace it with a real constraint, such as `material_ui: ^1.12.0`.
- Check your localization delegates. Flutter's 3.50 announcement says the fix updates them too. If your app still lists `GlobalMaterialLocalizations` or `GlobalCupertinoLocalizations` from `flutter_localizations`, switch to the `material_ui` and `cupertino_ui` versions.
- Other dependencies that still build widgets from `package:flutter/material.dart` need `MaterialUiCompatibilityBridge` around them. The [material_ui migration guide](https://pub.dev/packages/material_ui) shows how.

## 3. Update the dependency

```yaml
dependencies:
  flutter_autocomplete: ^0.1.0
  material_ui: ^1.12.0
```

Then run `flutter pub get`. You have to change the constraint by hand: pub treats 0.1.0 as a breaking release, so a `^0.0.x` constraint never resolves to it.

## 4. Check the code that builds fields

The field API is the same as in 0.0.13. Only the source of the Material types changes, so a file that builds fields needs this import change and nothing else:

```diff
-import 'package:flutter/material.dart';
 import 'package:flutter_autocomplete/flutter_autocomplete.dart';
+import 'package:material_ui/material_ui.dart';
```

After the change, the same code builds the app shell, the theme, and the field decoration from `material_ui`:

```dart
import 'package:flutter_autocomplete/flutter_autocomplete.dart';
import 'package:material_ui/material_ui.dart';

class FruitApp extends StatelessWidget {
  const FruitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: Scaffold(
        body: AutocompleteField<String>.single(
          options: const ['Apple', 'Banana', 'Cherry'],
          getOptionLabel: (option) => option,
          decoration: const InputDecoration(labelText: 'Fruit'),
        ),
      ),
    );
  }
}
```

- `MaterialApp`, `Scaffold`, `ThemeData`, and `InputDecoration` must all come from `material_ui`.
- Set your theme on `material_ui`'s `MaterialApp`. The popup, option rows, and chips read their default colors from it.
- Material widgets returned by builder callbacks you pass to a field must come from `material_ui` too. A framework `ListTile` or `InkWell` can't find a `Material` ancestor inside the popup.

## 5. Verify

```bash
flutter analyze
flutter test
```

Then run the app, open a field, and pick an option.

## Troubleshooting

**`flutter pub get` fails with `requires SDK version ^3.14.0, version solving failed.`**

Your Flutter version is older than 3.50. On Flutter 3.44.2, for example, pub also prints `The current Dart SDK version is 3.12.2.` Do step 1, or stay on 0.0.13.

**`The argument type 'InputDecoration (where InputDecoration is defined in …/flutter/lib/src/material/input_decorator.dart)' can't be assigned to the parameter type 'InputDecoration (where InputDecoration is defined in …/material_ui-1.12.0/lib/src/input_decorator.dart)'.`**

The file still imports `package:flutter/material.dart`. Import `package:material_ui/material_ui.dart` instead.

**`No Material widget found. TextField widgets require a Material widget ancestor within the closest LookupBoundary.`**

The field is built under a `MaterialApp` or `Scaffold` from `package:flutter/material.dart`. Build the app shell with `material_ui`.

## Staying on 0.0.13

Keep this constraint until your app can migrate:

```yaml
dependencies:
  flutter_autocomplete: ^0.0.13
```

Pub never resolves it to 0.1.0. Version 0.0.13 still works on Flutter 3.50. It uses the deprecated `package:flutter/material.dart`, so it will stop compiling once Flutter removes that library.
