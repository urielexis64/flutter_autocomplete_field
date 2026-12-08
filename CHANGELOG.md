## 0.1.0

This release breaks apps on Flutter versions before 3.50 and apps that still use `package:flutter/material.dart`. See [BREAKING_CHANGES.md](https://github.com/urielexis64/flutter_autocomplete_field/blob/main/BREAKING_CHANGES.md) and the [migration guide](https://github.com/urielexis64/flutter_autocomplete_field/blob/main/MIGRATION.md).

* **Breaking:** Requires Flutter 3.50.0 or later and Dart 3.14.0 or later. Apps on older Flutter versions can stay on `0.0.13`.
* **Breaking:** The fields are built with the standalone [`material_ui`](https://pub.dev/packages/material_ui) package instead of `package:flutter/material.dart`, which Flutter 3.50 deprecates. The `decoration` parameter of every constructor now takes `material_ui`'s `InputDecoration`, and the fields must be hosted in a `material_ui` app: under a `package:flutter/material.dart` `MaterialApp` they throw "No Material widget found".
* Added a dependency on `material_ui: ^1.12.0`, which brings in `cupertino_ui`, `flutter_localizations`, and `intl`.
* Constructors, parameters, configuration classes, and selection, filtering, and async behavior are otherwise unchanged.
* Added a migration guide and a breaking-changes reference, and refreshed docs/example metadata for `0.1.0`.

## 0.0.13

* Added `AutocompleteBehaviorConfig.clearSelectionOnSelect` for transient pickers: single-select fields report each pick through `onChanged` and then return to an empty state, discarding the selected value, the input text, and the hosting form value without emitting an extra `null` notification.
* Fixed the popup reopening after a selection when the selection callback pushes a route, such as a loader dialog. Dismissing that route restores focus to the field, which previously re-triggered `openOnFocus` for a popup the selection had already closed. Only that first restored focus is ignored; taps, typing, dropdown-button presses, and clearing still open the popup, and `closeOnSelect: false` still keeps it open.
* Added regression coverage for transient selection across synchronous, async, creatable, and form flows, including dialog round-trips that restore field focus, and refreshed docs/example metadata for `0.0.13`.

## 0.0.12

* Creatable fields now create the typed value when the input is submitted from the keyboard action button (`Ok`/`Done`), reusing the same flow as tapping the create row instead of requiring a tap. Opt out with the new `AutocompleteCreatableConfig.createOnSubmit: false`.
* Added `textInputAction` and `onSubmitted` to all `AutocompleteField` constructors so the keyboard action button can be configured and submissions observed, including the embedded text field used inside chip-based multiple mode.
* Added regression coverage for submit-driven creation across single, multiple, and async modes, and refreshed docs/example metadata for `0.0.12`.

## 0.0.11

* Async fields now display the complete `optionsBuilder` response by default, preserving server-side filtering, ranking, and matches outside the visible option label.
* Made `AutocompleteFilterConfig.enabled` functional: supplied configs enable client-side filtering by default, while `enabled: false` bypasses matching and limiting. Synchronous fields retain their existing local-filtering default.
* Made collapsed hidden-count chips expandable, so tapping `+N` reveals all selected chips without focusing the field or opening the autocomplete popup.

## 0.0.10

* Added a `textStyle` parameter to all `AutocompleteField` constructors so the internal input text can be styled per widget without relying on a surrounding theme override.
* Applied `textStyle` consistently across single, multiple, async, and async-multiple input renderers, including the embedded text field used inside chip-based multiple mode.
* Added regression coverage for single and multiple text-style forwarding, and refreshed package docs/example metadata for `0.0.10`.

## 0.0.9

* Added `startAdornmentBuilder` to `AutocompleteRenderingConfig` so single-select fields can render a selected-value widget at the start of the input without replacing the underlying `TextField`.
* Kept the single-field `TextField` mounted when using a start adornment, including async focus/loading flows where the popup opens and remote options refresh.
* Refreshed package docs and the example cookbook for the `0.0.9` release, including a selected-value start-adornment example.

## 0.0.8

* Fixed controlled synchronous multiple-selection fields so `closeOnSelect: false` keeps the popup open after selection just like `asyncMultiple`, instead of recreating the internal form field and dropping popup state.
* Added `selectedBackgroundColor` and `unselectedBackgroundColor` to `AutocompleteSelectionConfig` so the default popup option tile backgrounds can be customized without supplying a custom option builder.
* Added regression coverage for controlled local-multiple popup persistence and popup row background customization, and refreshed release docs/example metadata for `0.0.8`.

## 0.0.7

* Fixed popup scrolling inside parent `SingleChildScrollView` widgets that use `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag`, so dragging the autocomplete popup no longer dismisses focus and closes the overlay.
* Preserved popup pagination/load-more notification handling while preventing popup scroll notifications from bubbling into ancestor scroll views.
* Added regression coverage for popup scrolling inside `onDrag` parent scroll views and refreshed release documentation for `0.0.7`.

## 0.0.6

* Fixed popup reopening when a user taps an already-focused field after selecting an option and the popup closes.
* Applied the focused-tap reopen behavior consistently across both single and multiple autocomplete input renderers.
* Added regression coverage for single and multiple focus flows, and refreshed release documentation for `0.0.6`.

## 0.0.5

* Added `enabled` and `readOnly` support across all `AutocompleteField` constructors so disabled and immutable form states can be modeled explicitly.
* Improved popup positioning during on-screen keyboard metric changes and parent scrolling so the overlay stays attached to the field and repositions when available space changes.
* Updated package docs and the example cookbook for the `0.0.5` release, including interaction-state guidance.

## 0.0.4

* Fixed async multiple selection flows so the popup can remain open across repeated selections even when `clearInputOnSelect` clears the field.
* Fixed async single and async multiple form-field synchronization so external value patches refresh the field without forcing a widget `key` change.
* Updated package docs and the example app to demonstrate the new async patching behavior for the `0.0.4` release.

## 0.0.3

* Fixed async single-select focus loading when the field has an initial value, so tapping the field opens the overlay and fetches options as expected.
* Refreshed release metadata and installation docs for the `0.0.3` package release.

## 0.0.2+1

* Added async pagination support for remote option loading.
* Added async behavior controls: `loadOnlyOnce`, `searchOnEmptyQuery`, and local filtering after first load.
* Improved selection/popup behavior in single and multiple modes, including async refocus/select/unselect flows.
* Expanded customization options (chip layouts, option highlighting, dropdown/disabled options, popup animation).
* Improved documentation and example app with cookbook-style demos and pub.dev metadata updates.

## 0.0.1

* Initial reusable `AutocompleteField<T>` package implementation.
* Added MUI-inspired filtering, controller, popup, chips, theming, examples, and tests.
