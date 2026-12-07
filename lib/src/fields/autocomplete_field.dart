import 'package:material_ui/material_ui.dart';

import '../configs/autocomplete_async_config.dart';
import '../configs/autocomplete_behavior_config.dart';
import '../configs/autocomplete_chip_config.dart';
import '../configs/autocomplete_clear_button_config.dart';
import '../configs/autocomplete_creatable_config.dart';
import '../configs/autocomplete_dropdown_button_config.dart';
import '../configs/autocomplete_filter_config.dart';
import '../configs/autocomplete_grouping_config.dart';
import '../configs/autocomplete_popup_config.dart';
import '../configs/autocomplete_rendering_config.dart';
import '../configs/autocomplete_selection_config.dart';
import '../models/autocomplete_typedefs.dart';
import 'autocomplete_field_configuration.dart';
import 'autocomplete_field_view.dart';

/// {@template autocomplete.noKeyboardSupport}
/// This package is mobile-first and does not implement physical keyboard
/// shortcuts, arrow navigation, Home/End handling, or Escape behavior.
///
/// The keyboard action button is supported: `textInputAction` configures it,
/// `onSubmitted` reports submissions, and
/// `AutocompleteCreatableConfig.createOnSubmit` creates the typed value when
/// the input is submitted.
/// {@endtemplate}
///
/// {@template autocomplete.formIntegration}
/// All constructors integrate with Flutter forms:
/// - `validator` validates current selection;
/// - `onSaved` persists selection on form save;
/// - `autovalidateMode` controls validation timing.
/// {@endtemplate}
///
/// {@template autocomplete.interactionStates}
/// Interaction flags:
/// - `enabled: false` disables the field and its form participation.
/// - `readOnly: true` keeps enabled styling but blocks text edits, selection
///   changes, clearing, and chip deletion.
/// {@endtemplate}
///
/// Mobile-first autocomplete input with focused constructors per mode.
///
/// The package does not support physical keyboard navigation, desktop-style
/// shortcut handling, or virtualized option lists.
///
/// Every constructor integrates with Flutter forms through `validator`,
/// `onSaved`, and `autovalidateMode`.
class AutocompleteField<T> extends StatelessWidget {
  /// Internal constructor used by mode-specific public factories.
  const AutocompleteField._({
    required AutocompleteFieldConfiguration<T> configuration,
    super.key,
  }) : _configuration = configuration;

  /// Normalized field configuration consumed by [AutocompleteFieldView].
  final AutocompleteFieldConfiguration<T> _configuration;

  /// Creates a single-select autocomplete backed by a synchronous option list.
  ///
  /// Use this mode when users should choose at most one value from local
  /// in-memory options.
  ///
  /// {@macro autocomplete.formIntegration}
  ///
  /// {@macro autocomplete.interactionStates}
  ///
  /// {@macro autocomplete.noKeyboardSupport}
  ///
  /// This constructor supports `Form` validation through
  /// `FormFieldValidator<T?>`.
  ///
  /// ```dart
  /// AutocompleteField.single<String>(
  ///   options: const ['Apple', 'Banana', 'Cherry'],
  ///   getOptionLabel: (option) => option,
  ///   decoration: const InputDecoration(
  ///     labelText: 'Fruit',
  ///     border: OutlineInputBorder(),
  ///   ),
  /// )
  /// ```
  factory AutocompleteField.single({
    Key? key,
    required List<T> options,
    T? value,
    ValueChanged<T?>? onChanged,
    AutocompleteOptionLabel<T>? getOptionLabel,
    AutocompleteCreatableConfig<T>? creatableConfig,
    AutocompleteGroupingConfig<T>? groupingConfig,
    AutocompleteBehaviorConfig behaviorConfig =
        const AutocompleteBehaviorConfig(),
    AutocompleteFilterConfig<T>? filterConfig,
    AutocompleteRenderingConfig<T>? renderingConfig,
    AutocompletePopupConfig popupConfig = const AutocompletePopupConfig(),
    AutocompleteClearButtonConfig clearButtonConfig =
        const AutocompleteClearButtonConfig(),
    AutocompleteDropdownButtonConfig dropdownButtonConfig =
        const AutocompleteDropdownButtonConfig(),
    AutocompleteSelectionConfig<T> selectionConfig =
        const AutocompleteSelectionConfig(),
    AutocompleteOptionEquality<T>? isOptionEqualToValue,
    InputDecoration decoration = const InputDecoration(),
    TextStyle? textStyle,
    TextEditingController? controller,
    FocusNode? focusNode,
    ValueChanged<String>? onSubmitted,
    TextInputAction? textInputAction,
    FormFieldValidator<T?>? validator,
    FormFieldSetter<T?>? onSaved,
    AutovalidateMode autovalidateMode = AutovalidateMode.disabled,
    bool enabled = true,
    bool readOnly = false,
    bool autofocus = false,
    bool Function(T option)? isOptionDisabled,
  }) {
    return AutocompleteField._(
      key: key,
      configuration: AutocompleteFieldConfiguration.single(
        options: options,
        value: value,
        onChanged: onChanged,
        getOptionLabel: getOptionLabel,
        creatableConfig: creatableConfig,
        groupingConfig: groupingConfig,
        behaviorConfig: behaviorConfig,
        filterConfig: filterConfig,
        renderingConfig: renderingConfig,
        popupConfig: popupConfig,
        clearButtonConfig: clearButtonConfig,
        dropdownButtonConfig: dropdownButtonConfig,
        selectionConfig: selectionConfig,
        autovalidateMode: autovalidateMode,
        isOptionEqualToValue: isOptionEqualToValue,
        decoration: decoration,
        textStyle: textStyle,
        controller: controller,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        textInputAction: textInputAction,
        validator: validator,
        onSaved: onSaved,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autofocus,
        isOptionDisabled: isOptionDisabled,
      ),
    );
  }

  /// Creates a multiple-select autocomplete that renders selections as chips.
  ///
  /// The field uses an [InputDecorator] plus a wrapping chip/input layout so it
  /// can grow vertically on mobile without overflowing.
  ///
  /// Use this mode when users can select many values and should see selections
  /// inline as chips.
  ///
  /// {@macro autocomplete.formIntegration}
  ///
  /// {@macro autocomplete.interactionStates}
  ///
  /// {@macro autocomplete.noKeyboardSupport}
  ///
  /// This constructor supports `Form` validation through
  /// `FormFieldValidator<List<T>>`.
  factory AutocompleteField.multiple({
    Key? key,
    required List<T> options,
    List<T> values = const [],
    ValueChanged<List<T>>? onChanged,
    AutocompleteOptionLabel<T>? getOptionLabel,
    AutocompleteCreatableConfig<T>? creatableConfig,
    AutocompleteGroupingConfig<T>? groupingConfig,
    AutocompleteBehaviorConfig behaviorConfig =
        const AutocompleteBehaviorConfig(
      closeOnSelect: false,
      clearInputOnSelect: true,
    ),
    AutocompleteFilterConfig<T>? filterConfig,
    AutocompleteRenderingConfig<T>? renderingConfig,
    AutocompletePopupConfig popupConfig = const AutocompletePopupConfig(),
    AutocompleteClearButtonConfig clearButtonConfig =
        const AutocompleteClearButtonConfig(),
    AutocompleteDropdownButtonConfig dropdownButtonConfig =
        const AutocompleteDropdownButtonConfig(),
    AutocompleteSelectionConfig<T> selectionConfig =
        const AutocompleteSelectionConfig(),
    AutocompleteChipConfig<T> chipConfig = const AutocompleteChipConfig(),
    AutocompleteOptionEquality<T>? isOptionEqualToValue,
    InputDecoration decoration = const InputDecoration(),
    TextStyle? textStyle,
    TextEditingController? controller,
    FocusNode? focusNode,
    ValueChanged<String>? onSubmitted,
    TextInputAction? textInputAction,
    FormFieldValidator<List<T>>? validator,
    FormFieldSetter<List<T>>? onSaved,
    AutovalidateMode autovalidateMode = AutovalidateMode.disabled,
    bool enabled = true,
    bool readOnly = false,
    bool autofocus = false,
    bool Function(T option)? isOptionDisabled,
  }) {
    return AutocompleteField._(
      key: key,
      configuration: AutocompleteFieldConfiguration.multiple(
        options: options,
        values: values,
        onValuesChanged: onChanged,
        getOptionLabel: getOptionLabel,
        creatableConfig: creatableConfig,
        groupingConfig: groupingConfig,
        behaviorConfig: behaviorConfig,
        filterConfig: filterConfig,
        renderingConfig: renderingConfig,
        popupConfig: popupConfig,
        clearButtonConfig: clearButtonConfig,
        dropdownButtonConfig: dropdownButtonConfig,
        selectionConfig: selectionConfig,
        autovalidateMode: autovalidateMode,
        chipConfig: chipConfig,
        isOptionEqualToValue: isOptionEqualToValue,
        decoration: decoration,
        textStyle: textStyle,
        controller: controller,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        textInputAction: textInputAction,
        validator: validator,
        onSaved: onSaved,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autofocus,
        isOptionDisabled: isOptionDisabled,
      ),
    );
  }

  /// Creates an async single-select autocomplete.
  ///
  /// Use this mode when options come from asynchronous data sources such as an
  /// API or local database query.
  ///
  /// {@macro autocomplete.formIntegration}
  ///
  /// {@macro autocomplete.interactionStates}
  ///
  /// {@macro autocomplete.noKeyboardSupport}
  ///
  /// This constructor supports `Form` validation through
  /// `FormFieldValidator<T?>`.
  ///
  /// ```dart
  /// AutocompleteField.async<String>(
  ///   asyncConfig: AutocompleteAsyncConfig(
  ///     optionsBuilder: repository.searchCities,
  ///   ),
  ///   getOptionLabel: (option) => option,
  /// )
  /// ```
  factory AutocompleteField.async({
    Key? key,
    required AutocompleteAsyncConfig<T> asyncConfig,
    T? value,
    ValueChanged<T?>? onChanged,
    AutocompleteOptionLabel<T>? getOptionLabel,
    AutocompleteCreatableConfig<T>? creatableConfig,
    AutocompleteGroupingConfig<T>? groupingConfig,
    AutocompleteBehaviorConfig behaviorConfig =
        const AutocompleteBehaviorConfig(),
    AutocompleteFilterConfig<T>? filterConfig,
    AutocompleteRenderingConfig<T>? renderingConfig,
    AutocompletePopupConfig popupConfig = const AutocompletePopupConfig(),
    AutocompleteClearButtonConfig clearButtonConfig =
        const AutocompleteClearButtonConfig(),
    AutocompleteDropdownButtonConfig dropdownButtonConfig =
        const AutocompleteDropdownButtonConfig(),
    AutocompleteSelectionConfig<T> selectionConfig =
        const AutocompleteSelectionConfig(),
    AutocompleteOptionEquality<T>? isOptionEqualToValue,
    InputDecoration decoration = const InputDecoration(),
    TextStyle? textStyle,
    TextEditingController? controller,
    FocusNode? focusNode,
    ValueChanged<String>? onSubmitted,
    TextInputAction? textInputAction,
    FormFieldValidator<T?>? validator,
    FormFieldSetter<T?>? onSaved,
    AutovalidateMode autovalidateMode = AutovalidateMode.disabled,
    bool enabled = true,
    bool readOnly = false,
    bool autofocus = false,
    bool Function(T option)? isOptionDisabled,
  }) {
    return AutocompleteField._(
      key: key,
      configuration: AutocompleteFieldConfiguration.asyncSingle(
        asyncConfig: asyncConfig,
        value: value,
        onChanged: onChanged,
        getOptionLabel: getOptionLabel,
        creatableConfig: creatableConfig,
        groupingConfig: groupingConfig,
        behaviorConfig: behaviorConfig,
        filterConfig: filterConfig,
        renderingConfig: renderingConfig,
        popupConfig: popupConfig,
        clearButtonConfig: clearButtonConfig,
        dropdownButtonConfig: dropdownButtonConfig,
        selectionConfig: selectionConfig,
        autovalidateMode: autovalidateMode,
        isOptionEqualToValue: isOptionEqualToValue,
        decoration: decoration,
        textStyle: textStyle,
        controller: controller,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        textInputAction: textInputAction,
        validator: validator,
        onSaved: onSaved,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autofocus,
        isOptionDisabled: isOptionDisabled,
      ),
    );
  }

  /// Creates an async multiple-select autocomplete.
  ///
  /// Use this mode when options are loaded asynchronously and users may select
  /// more than one value.
  ///
  /// {@macro autocomplete.formIntegration}
  ///
  /// {@macro autocomplete.interactionStates}
  ///
  /// {@macro autocomplete.noKeyboardSupport}
  ///
  /// This constructor supports `Form` validation through
  /// `FormFieldValidator<List<T>>`.
  factory AutocompleteField.asyncMultiple({
    Key? key,
    required AutocompleteAsyncConfig<T> asyncConfig,
    List<T> values = const [],
    ValueChanged<List<T>>? onChanged,
    AutocompleteOptionLabel<T>? getOptionLabel,
    AutocompleteCreatableConfig<T>? creatableConfig,
    AutocompleteGroupingConfig<T>? groupingConfig,
    AutocompleteBehaviorConfig behaviorConfig =
        const AutocompleteBehaviorConfig(
      closeOnSelect: false,
      clearInputOnSelect: true,
    ),
    AutocompleteFilterConfig<T>? filterConfig,
    AutocompleteRenderingConfig<T>? renderingConfig,
    AutocompletePopupConfig popupConfig = const AutocompletePopupConfig(),
    AutocompleteClearButtonConfig clearButtonConfig =
        const AutocompleteClearButtonConfig(),
    AutocompleteDropdownButtonConfig dropdownButtonConfig =
        const AutocompleteDropdownButtonConfig(),
    AutocompleteSelectionConfig<T> selectionConfig =
        const AutocompleteSelectionConfig(),
    AutocompleteChipConfig<T> chipConfig = const AutocompleteChipConfig(),
    AutocompleteOptionEquality<T>? isOptionEqualToValue,
    InputDecoration decoration = const InputDecoration(),
    TextStyle? textStyle,
    TextEditingController? controller,
    FocusNode? focusNode,
    ValueChanged<String>? onSubmitted,
    TextInputAction? textInputAction,
    FormFieldValidator<List<T>>? validator,
    FormFieldSetter<List<T>>? onSaved,
    AutovalidateMode autovalidateMode = AutovalidateMode.disabled,
    bool enabled = true,
    bool readOnly = false,
    bool autofocus = false,
    bool Function(T option)? isOptionDisabled,
  }) {
    return AutocompleteField._(
      key: key,
      configuration: AutocompleteFieldConfiguration.asyncMultiple(
        asyncConfig: asyncConfig,
        values: values,
        onValuesChanged: onChanged,
        getOptionLabel: getOptionLabel,
        creatableConfig: creatableConfig,
        groupingConfig: groupingConfig,
        behaviorConfig: behaviorConfig,
        filterConfig: filterConfig,
        renderingConfig: renderingConfig,
        popupConfig: popupConfig,
        clearButtonConfig: clearButtonConfig,
        dropdownButtonConfig: dropdownButtonConfig,
        selectionConfig: selectionConfig,
        autovalidateMode: autovalidateMode,
        chipConfig: chipConfig,
        isOptionEqualToValue: isOptionEqualToValue,
        decoration: decoration,
        textStyle: textStyle,
        controller: controller,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        textInputAction: textInputAction,
        validator: validator,
        onSaved: onSaved,
        enabled: enabled,
        readOnly: readOnly,
        autofocus: autofocus,
        isOptionDisabled: isOptionDisabled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_configuration.isMultiple) {
      if (_configuration.isAsync) {
        return _AsyncMultipleAutocompleteFormField<T>(
          configuration: _configuration,
        );
      }
      return _MultipleAutocompleteFormField<T>(
        configuration: _configuration,
      );
    }

    if (_configuration.isAsync) {
      return _AsyncSingleAutocompleteFormField<T>(
        configuration: _configuration,
      );
    }

    return FormField<T>(
      key: ValueKey<Object?>(_configuration.value),
      enabled: _configuration.enabled,
      initialValue: _configuration.value,
      validator: _configuration.singleValidator,
      onSaved: _configuration.singleOnSaved,
      autovalidateMode: _configuration.autovalidateMode,
      builder: (state) {
        final configuration = _configuration.copyWith(
          value: state.value,
          onChanged: (value) {
            state.didChange(value);
            _configuration.onChanged?.call(value);
          },
          resetFormValue: () => state.didChange(null),
          decoration: _configuration.decoration.copyWith(
            errorText: state.errorText,
          ),
        );
        return AutocompleteFieldView<T>(configuration: configuration);
      },
    );
  }
}

class _MultipleAutocompleteFormField<T> extends StatefulWidget {
  const _MultipleAutocompleteFormField({required this.configuration});

  final AutocompleteFieldConfiguration<T> configuration;

  @override
  State<_MultipleAutocompleteFormField<T>> createState() =>
      _MultipleAutocompleteFormFieldState<T>();
}

class _MultipleAutocompleteFormFieldState<T>
    extends State<_MultipleAutocompleteFormField<T>> {
  final GlobalKey<FormFieldState<List<T>>> _formFieldKey =
      GlobalKey<FormFieldState<List<T>>>();

  @override
  void didUpdateWidget(covariant _MultipleAutocompleteFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.configuration.values ?? <T>[];
    final current = widget.configuration.values ?? <T>[];
    if (_listEquals(previous, current)) {
      return;
    }

    final state = _formFieldKey.currentState;
    if (state == null) {
      return;
    }

    final nextValues = List<T>.unmodifiable(current);
    if (_listEquals(state.value ?? <T>[], nextValues)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final currentState = _formFieldKey.currentState;
      if (currentState == null ||
          _listEquals(currentState.value ?? <T>[], nextValues)) {
        return;
      }
      currentState.didChange(nextValues);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FormField<List<T>>(
      key: _formFieldKey,
      enabled: widget.configuration.enabled,
      initialValue: List<T>.from(widget.configuration.values ?? const []),
      validator: widget.configuration.multipleValidator,
      onSaved: widget.configuration.multipleOnSaved,
      autovalidateMode: widget.configuration.autovalidateMode,
      builder: (state) {
        final configuration = widget.configuration.copyWith(
          values: List<T>.from(state.value ?? const []),
          onValuesChanged: (values) {
            final nextValues = List<T>.unmodifiable(values);
            state.didChange(nextValues);
            widget.configuration.onValuesChanged?.call(nextValues);
          },
          decoration: widget.configuration.decoration.copyWith(
            errorText: state.errorText,
          ),
        );
        return AutocompleteFieldView<T>(configuration: configuration);
      },
    );
  }

  bool _listEquals(List<T> a, List<T> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var index = 0; index < a.length; index += 1) {
      if (!_isEqual(a[index], b[index])) {
        return false;
      }
    }
    return true;
  }

  bool _isEqual(T option, T value) {
    return widget.configuration.isOptionEqualToValue?.call(option, value) ??
        option == value;
  }
}

class _AsyncMultipleAutocompleteFormField<T> extends StatefulWidget {
  const _AsyncMultipleAutocompleteFormField({required this.configuration});

  final AutocompleteFieldConfiguration<T> configuration;

  @override
  State<_AsyncMultipleAutocompleteFormField<T>> createState() =>
      _AsyncMultipleAutocompleteFormFieldState<T>();
}

class _AsyncMultipleAutocompleteFormFieldState<T>
    extends State<_AsyncMultipleAutocompleteFormField<T>> {
  final GlobalKey<FormFieldState<List<T>>> _formFieldKey =
      GlobalKey<FormFieldState<List<T>>>();

  @override
  void didUpdateWidget(
    covariant _AsyncMultipleAutocompleteFormField<T> oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.configuration.values ?? <T>[];
    final current = widget.configuration.values ?? <T>[];
    if (_listEquals(previous, current)) {
      return;
    }

    final state = _formFieldKey.currentState;
    if (state == null) {
      return;
    }

    final nextValues = List<T>.unmodifiable(current);
    if (_listEquals(state.value ?? <T>[], nextValues)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final currentState = _formFieldKey.currentState;
      if (currentState == null ||
          _listEquals(currentState.value ?? <T>[], nextValues)) {
        return;
      }
      currentState.didChange(nextValues);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FormField<List<T>>(
      key: _formFieldKey,
      enabled: widget.configuration.enabled,
      initialValue: List<T>.from(widget.configuration.values ?? const []),
      validator: widget.configuration.multipleValidator,
      onSaved: widget.configuration.multipleOnSaved,
      autovalidateMode: widget.configuration.autovalidateMode,
      builder: (state) {
        final configuration = widget.configuration.copyWith(
          values: List<T>.from(state.value ?? const []),
          onValuesChanged: (values) {
            final nextValues = List<T>.unmodifiable(values);
            state.didChange(nextValues);
            widget.configuration.onValuesChanged?.call(nextValues);
          },
          decoration: widget.configuration.decoration.copyWith(
            errorText: state.errorText,
          ),
        );
        return AutocompleteFieldView<T>(configuration: configuration);
      },
    );
  }

  bool _listEquals(List<T> a, List<T> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var index = 0; index < a.length; index += 1) {
      if (!_isEqual(a[index], b[index])) {
        return false;
      }
    }
    return true;
  }

  bool _isEqual(T option, T value) {
    return widget.configuration.isOptionEqualToValue?.call(option, value) ??
        option == value;
  }
}

class _AsyncSingleAutocompleteFormField<T> extends StatefulWidget {
  const _AsyncSingleAutocompleteFormField({required this.configuration});

  final AutocompleteFieldConfiguration<T> configuration;

  @override
  State<_AsyncSingleAutocompleteFormField<T>> createState() =>
      _AsyncSingleAutocompleteFormFieldState<T>();
}

class _AsyncSingleAutocompleteFormFieldState<T>
    extends State<_AsyncSingleAutocompleteFormField<T>> {
  final GlobalKey<FormFieldState<T>> _formFieldKey =
      GlobalKey<FormFieldState<T>>();

  @override
  void didUpdateWidget(
      covariant _AsyncSingleAutocompleteFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.configuration.value;
    final current = widget.configuration.value;
    if (_isSameValue(previous, current)) {
      return;
    }

    final state = _formFieldKey.currentState;
    if (state == null || _isSameValue(state.value, current)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final currentState = _formFieldKey.currentState;
      if (currentState == null || _isSameValue(currentState.value, current)) {
        return;
      }
      currentState.didChange(current);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      key: _formFieldKey,
      enabled: widget.configuration.enabled,
      initialValue: widget.configuration.value,
      validator: widget.configuration.singleValidator,
      onSaved: widget.configuration.singleOnSaved,
      autovalidateMode: widget.configuration.autovalidateMode,
      builder: (state) {
        final configuration = widget.configuration.copyWith(
          value: state.value,
          onChanged: (value) {
            state.didChange(value);
            widget.configuration.onChanged?.call(value);
          },
          resetFormValue: () => state.didChange(null),
          decoration: widget.configuration.decoration.copyWith(
            errorText: state.errorText,
          ),
        );
        return AutocompleteFieldView<T>(configuration: configuration);
      },
    );
  }

  bool _isSameValue(T? previous, T? current) {
    if (previous == null || current == null) {
      return previous == current;
    }
    return widget.configuration.isOptionEqualToValue?.call(previous, current) ??
        previous == current;
  }
}
