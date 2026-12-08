# Breaking changes

This file lists the changes that can break an app when it upgrades `flutter_autocomplete`, newest first. To upgrade, follow [MIGRATION.md](MIGRATION.md).

## 0.1.0

Pub treats an upgrade from 0.0.x to 0.1.0 as breaking, so `^0.0.x` constraints keep resolving to 0.0.13 until you change them.

### Flutter 3.50.0 and Dart 3.14.0 are required

- **Before:** `sdk: ">=3.0.0 <4.0.0"` and `flutter: ">=3.13.0"`.
- **Now:** `sdk: ^3.14.0` and `flutter: ">=3.50.0"`.
- **Why:** Flutter 3.50 deprecates `package:flutter/material.dart`. Its replacement, `material_ui`, needs Flutter 3.47 or later, and 0.1.0 targets the release that deprecated the old library.
- **Who is affected:** apps on Flutter versions before 3.50. `flutter pub get` fails because `flutter_autocomplete` `requires SDK version ^3.14.0`.

### Material widgets come from material_ui

- **Before:** the package was built on `package:flutter/material.dart`.
- **Now:** it is built on `package:material_ui/material_ui.dart`. `material_ui` defines its own `InputDecoration`, `Theme`, `Material`, and other Material classes, and they are not interchangeable with the framework's classes:
  - The `decoration` parameter of `AutocompleteField.single`, `AutocompleteField.multiple`, `AutocompleteField.async`, and `AutocompleteField.asyncMultiple` takes `material_ui`'s `InputDecoration`.
  - The fields need a `material_ui` `Material` above them, which `material_ui`'s `MaterialApp` and `Scaffold` provide.
  - The popup, option rows, and chips read their default colors from `material_ui`'s `Theme`.
- **Why:** Flutter 3.50 deprecates `package:flutter/material.dart` and `package:flutter/cupertino.dart` in favor of the standalone `material_ui` and `cupertino_ui` packages.
- **Who is affected:** apps that still import `package:flutter/material.dart` in the files that build fields or in the app shell above them.
  - Passing a framework `InputDecoration` fails to compile with `The argument type 'InputDecoration (where InputDecoration is defined in …/flutter/lib/src/material/input_decorator.dart)' can't be assigned to the parameter type 'InputDecoration (where InputDecoration is defined in …/material_ui-1.12.0/lib/src/input_decorator.dart)'.`
  - A field built under a framework `MaterialApp` or `Scaffold` throws `No Material widget found.` at runtime.

### New dependency on material_ui

- **Now:** the package depends on `material_ui: ^1.12.0`, which brings in `cupertino_ui`, `flutter_localizations`, and `intl`.
- **Who is affected:** apps whose constraints on those packages conflict with the versions `material_ui` needs. `flutter pub get` reports the conflict.

### Unchanged

Constructors, parameters (apart from the `InputDecoration` type), configuration classes, callbacks, and selection, filtering, and async behavior are the same as in 0.0.13.
