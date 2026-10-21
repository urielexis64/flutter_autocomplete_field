/// Shared interaction behavior for an autocomplete field.
class AutocompleteBehaviorConfig {
  /// Creates behavior flags used by all field modes.
  ///
  /// Throws an [AssertionError] when [disableCloseOnSelect] and
  /// [closeOnSelect] are both `true`, because those settings conflict.
  const AutocompleteBehaviorConfig({
    this.openOnFocus = true,
    this.autoHighlight = false,
    this.clearOnBlur = true,
    this.blurOnSelect = false,
    this.disableCloseOnSelect = false,
    this.filterSelectedOptions = false,
    this.closeOnSelect = true,
    this.clearInputOnSelect = false,
    this.clearSelectionOnSelect = false,
    this.showOptionsOnEmptyInput = true,
    this.toggleSelectionOnTap = true,
  }) : assert(
          !(disableCloseOnSelect && closeOnSelect),
          'disableCloseOnSelect and closeOnSelect cannot both be true.',
        );

  /// Opens the popup when the field receives focus.
  final bool openOnFocus;

  /// Marks the first visible option as highlighted.
  ///
  /// This affects rendering only and does not implement keyboard navigation.
  final bool autoHighlight;

  /// Clears active query text when focus is lost.
  ///
  /// In single mode, this may reset the visible text back to the selected
  /// value label.
  final bool clearOnBlur;

  /// Removes focus from the field after selecting or deselecting an option.
  final bool blurOnSelect;

  /// Prevents the popup from closing after selection.
  ///
  /// Use this mostly for multiple mode flows where users pick many options.
  final bool disableCloseOnSelect;

  /// Deprecated compatibility-style flag retained for API parity.
  ///
  /// The current package behavior is driven by [AutocompleteSelectionConfig].
  /// This flag is currently not consumed by the internal selection pipeline.
  final bool filterSelectedOptions;

  /// Closes the popup after selection when [disableCloseOnSelect] is `false`.
  final bool closeOnSelect;

  /// Clears input text after selecting or deselecting an option.
  ///
  /// In multiple mode this helps users continue entering additional values.
  final bool clearInputOnSelect;

  /// Discards the selected value right after it is reported.
  ///
  /// Use this for transient pickers that dispatch each pick through
  /// `onChanged` and must return to an empty state instead of displaying the
  /// selected label, such as an async search that acts on the chosen option
  /// and then resets for the next search.
  ///
  /// The selection callback receives the picked value; the automatic reset
  /// emits no extra `null` notification. Form state is reset together with the
  /// visible value, so `validator` and `onSaved` observe `null` rather than a
  /// transient pick.
  ///
  /// A parent that stores the pick and re-asserts it through `value` still
  /// wins, because external value patching takes precedence over the reset.
  /// Act on the pick inside the selection callback instead of feeding it back.
  ///
  /// Applies to single-selection modes only. Multiple mode renders selections
  /// as chips and ignores this flag.
  final bool clearSelectionOnSelect;

  /// Allows showing options when the query input is empty.
  final bool showOptionsOnEmptyInput;

  /// Allows tapping an already-selected option in the popup to unselect it.
  final bool toggleSelectionOnTap;
}
