import 'package:material_ui/material_ui.dart';

import '../async/async_options_controller.dart';
import '../chips/autocomplete_chip_wrap.dart';
import '../configs/autocomplete_async_pagination_config.dart';
import '../configs/autocomplete_creatable_config.dart';
import '../configs/autocomplete_popup_config.dart';
import '../filtering/default_filter.dart';
import '../popup/autocomplete_popup.dart';
import 'autocomplete_field_configuration.dart';
import 'single_autocomplete_input.dart';

/// Calculated popup geometry relative to the overlay coordinate space.
class _PopupPlacement {
  /// Creates immutable placement values for the popup surface.
  const _PopupPlacement({
    required this.followerAnchor,
    required this.targetAnchor,
    required this.horizontalOffset,
    required this.verticalOffset,
    required this.width,
    required this.maxHeight,
  });

  /// Popup anchor used by the follower layer.
  final Alignment followerAnchor;

  /// Field anchor used by the follower layer.
  final Alignment targetAnchor;

  /// Horizontal delta from the field anchor to the popup anchor.
  final double horizontalOffset;

  /// Vertical gap between field and popup.
  final double verticalOffset;

  /// Popup width.
  final double width;

  /// Maximum height available for popup content.
  final double maxHeight;
}

/// Internal stateful renderer for autocomplete field behavior.
///
/// Responsibilities:
/// - synchronize selection and query state;
/// - orchestrate async loading/debouncing;
/// - manage popup overlay visibility and placement;
/// - compose either single-input or chip-input presentation.
class AutocompleteFieldView<T> extends StatefulWidget {
  /// Creates a field view from a normalized [configuration].
  const AutocompleteFieldView({required this.configuration, super.key});

  /// Complete behavior/rendering configuration for this instance.
  final AutocompleteFieldConfiguration<T> configuration;

  @override
  State<AutocompleteFieldView<T>> createState() =>
      _AutocompleteFieldViewState<T>();
}

/// Stateful implementation for [AutocompleteFieldView].
///
/// Private state is intentionally centralized here to keep mode-specific
/// constructors in [AutocompleteField] small and declarative.
class _AutocompleteFieldViewState<T> extends State<AutocompleteFieldView<T>>
    with WidgetsBindingObserver {
  /// Cross-instance cache used by `loadOnlyOnce` across recreated widgets.
  ///
  /// Keys come from stable externally managed field objects
  /// (`controller`/`focusNode`).
  static final Map<Object, List<Object?>> _loadOnlyOnceOptionsCache =
      <Object, List<Object?>>{};

  /// Controls whether the popup overlay is shown.
  final OverlayPortalController _overlayController = OverlayPortalController();

  /// Layer link that keeps the popup attached to the field while it moves.
  final LayerLink _fieldLayerLink = LayerLink();

  /// Key for measuring and anchoring the field container.
  final GlobalKey _fieldKey = GlobalKey();

  /// Shared tap-region identifier used to detect outside taps.
  final Object _tapRegionGroupId = Object();

  /// Query text controller (owned locally unless externally provided).
  late TextEditingController _controller;

  /// Focus node (owned locally unless externally provided).
  late FocusNode _focusNode;

  /// Whether this state object owns [_controller] disposal.
  late bool _ownsController;

  /// Whether this state object owns [_focusNode] disposal.
  late bool _ownsFocusNode;

  /// Async request coordinator for async modes.
  AsyncOptionsController<T>? _asyncController;

  /// Current selected values for multiple mode.
  List<T> _selectedValues = <T>[];

  /// Current selected value for single mode.
  T? _selectedValue;

  /// Latest async options payload.
  List<T> _asyncOptions = const [];

  /// Whether an async request is currently in-flight.
  bool _isLoading = false;

  /// Whether async options have been loaded at least once for current config.
  bool _hasLoadedAsyncOptions = false;

  /// Whether an eligible async request has already been executed once.
  bool _hasRequestedAsyncOptionsOnce = false;

  /// Whether a non-search-as-type focus bootstrap request already ran.
  bool _hasTriggeredFocusBootstrapLoad = false;

  /// Whether an async next-page request is currently in-flight.
  bool _isLoadingMore = false;

  /// Whether a debounced async request is pending.
  bool _isDebouncing = false;

  /// Current loaded page number for async pagination.
  int _currentAsyncPage = 0;

  /// Whether additional async pages are available.
  bool _hasMoreAsyncResults = false;

  /// Token used to ignore stale async pagination responses.
  int _paginationRequestId = 0;

  /// Whether popup is currently open.
  bool _isOpen = false;

  /// Whether a user interaction should open the popup after focus is acquired.
  bool _pendingOpenOnFocus = false;

  /// Whether the next focus gain should not reopen the popup.
  ///
  /// A selection that closes the popup can run consumer logic which pushes a
  /// route, such as a loader dialog. Dismissing that route restores focus to
  /// the field, and `openOnFocus` would otherwise reopen the popup the
  /// selection just closed. Explicit interactions clear this flag.
  bool _suppressOpenOnFocus = false;

  /// Measured field width used as popup-width fallback.
  double? _fieldWidth;

  /// Whether selected text should be ignored as an active filter query.
  bool _suppressSelectedLabelQuery = false;

  /// Last valid popup placement kept during transient metric/layout churn.
  _PopupPlacement? _lastPopupPlacement;

  /// Coalesces post-frame placement refreshes during keyboard animation.
  bool _hasScheduledPopupRefresh = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _configureTextEditingController();
    _configureFocusNode();
    _syncSelectionFromConfiguration(resetText: true);
    _resetAsyncPaginationState();
    _configureAsyncController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureFieldWidth());
  }

  @override
  void didUpdateWidget(covariant AutocompleteFieldView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.configuration.controller != widget.configuration.controller) {
      _replaceController(oldWidget.configuration.controller);
    }
    if (oldWidget.configuration.focusNode != widget.configuration.focusNode) {
      _replaceFocusNode(oldWidget.configuration.focusNode);
    }
    if (oldWidget.configuration.asyncConfig !=
        widget.configuration.asyncConfig) {
      _asyncController?.dispose();
      _configureAsyncController();
      _restoreLoadOnlyOnceCacheIfAvailable();
    }
    if (_didExternalSelectionChange(oldWidget.configuration)) {
      final shouldResetText = _config.isMultiple || _config.value == null;
      _syncSelectionFromConfiguration(resetText: shouldResetText);
    }
    if (!_config.canMutateValue) {
      _closePopup();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureFieldWidth());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_config.isAsync && _loadOnlyOnce && !_hasLoadedAsyncOptions) {
      _restoreLoadOnlyOnceCacheIfAvailable();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _asyncController?.dispose();
    _focusNode.removeListener(_handleFocusChange);
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureFieldWidth());

    final field = widget.configuration.isMultiple
        ? AutocompleteChipWrap<T>(
            values: _selectedValues,
            getOptionLabel: widget.configuration.getOptionLabel,
            isFixed: _isFixedChip,
            onDelete: _removeValue,
            controller: _controller,
            focusNode: _focusNode,
            decoration: widget.configuration.decoration,
            textStyle: widget.configuration.textStyle,
            enabled: widget.configuration.enabled,
            readOnly: widget.configuration.readOnly,
            autofocus: widget.configuration.autofocus,
            chipConfig: widget.configuration.chipConfig!,
            onTap: _handleFieldTap,
            renderingConfig: widget.configuration.renderingConfig,
            suffixIcon: _buildTrailingButtons(),
            onChanged: _handleInputChanged,
            onSubmitted: _handleSubmitted,
            textInputAction: widget.configuration.textInputAction,
          )
        : SingleAutocompleteInput<T>(
            controller: _controller,
            focusNode: _focusNode,
            decoration: widget.configuration.decoration,
            textStyle: widget.configuration.textStyle,
            enabled: widget.configuration.enabled,
            readOnly: widget.configuration.readOnly,
            autofocus: widget.configuration.autofocus,
            onTap: _handleFieldTap,
            onChanged: _handleInputChanged,
            onSubmitted: _handleSubmitted,
            textInputAction: widget.configuration.textInputAction,
            suffixIcon: _buildTrailingButtons(),
            selectedValue: _selectedValue,
            selectedLabel: _selectedValue == null
                ? null
                : widget.configuration.getOptionLabel(_selectedValue as T),
            startAdornmentBuilder:
                widget.configuration.renderingConfig?.startAdornmentBuilder,
            selectedItemBuilder:
                widget.configuration.renderingConfig?.selectedItemBuilder,
          );

    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (context) {
        if (!_shouldRenderPopup) {
          return const SizedBox.shrink();
        }
        final targetRect = _resolveTargetRect(context);
        if (targetRect == null) {
          return const SizedBox.shrink();
        }

        final configuredWidth =
            widget.configuration.popupConfig.width ?? _fieldWidth;
        final resolvedPlacement = _resolvePopupPlacement(
          overlayContext: context,
          targetRect: targetRect,
          configuredWidth: configuredWidth,
        );
        if (resolvedPlacement != null) {
          _lastPopupPlacement = resolvedPlacement;
        }
        final placement = resolvedPlacement ?? _lastPopupPlacement;
        if (placement == null) {
          return const SizedBox.shrink();
        }
        final popupConfig = _resolvedPopupConfig(placement.maxHeight);

        return Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              child: CompositedTransformFollower(
                link: _fieldLayerLink,
                showWhenUnlinked: false,
                targetAnchor: placement.targetAnchor,
                followerAnchor: placement.followerAnchor,
                offset: Offset(
                  placement.horizontalOffset,
                  placement.verticalOffset,
                ),
                child: TapRegion(
                  groupId: _tapRegionGroupId,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: placement.width),
                    child: SizedBox(
                      width: placement.width,
                      child: AutocompletePopup<T>(
                        options: _visibleOptions,
                        query: _activeQuery,
                        getOptionLabel: widget.configuration.getOptionLabel,
                        isSelected: _isOptionSelected,
                        onOptionTap: _selectOption,
                        popupConfig: popupConfig,
                        selectionConfig: widget.configuration.selectionConfig,
                        groupingConfig: widget.configuration.groupingConfig,
                        renderingConfig: widget.configuration.renderingConfig,
                        isLoading: _isLoading,
                        highlightedOption: _highlightedOption,
                        createInput: _createOptionInput,
                        isOptionDisabled: widget.configuration.isOptionDisabled,
                        createLabel: _createOptionInput == null
                            ? null
                            : _config.creatableConfig?.createLabel?.call(
                                _createOptionInput!,
                              ),
                        onCreateTap: _handleCreateOption,
                        createOptionBuilder: widget
                            .configuration
                            .creatableConfig
                            ?.createOptionBuilder,
                        onReachedListEnd: _paginationConfig != null
                            ? _handlePopupReachedEnd
                            : null,
                        loadMoreTriggerOffset:
                            _paginationConfig?.loadMoreTriggerOffset ?? 120,
                        isLoadingMore: _isLoadingMore,
                        hasMoreResults: _hasMoreAsyncResults,
                        loadingMoreBuilder:
                            _paginationConfig?.loadingMoreBuilder,
                        endOfListBuilder: _paginationConfig?.endOfListBuilder,
                        showEndOfListIndicator:
                            _paginationConfig?.showEndOfListIndicator ?? false,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: TapRegion(
        groupId: _tapRegionGroupId,
        onTapOutside: (_) => _handleTapOutside(),
        child: CompositedTransformTarget(
          link: _fieldLayerLink,
          child: Container(key: _fieldKey, child: field),
        ),
      ),
    );
  }

  @override
  void didChangeMetrics() {
    if (!_isOpen) {
      return;
    }
    _schedulePopupRefresh();
  }

  /// Returns popup config with runtime-constrained [maxHeight].
  AutocompletePopupConfig _resolvedPopupConfig(double maxHeight) {
    final current = widget.configuration.popupConfig;
    return AutocompletePopupConfig(
      maxHeight: maxHeight,
      width: current.width,
      elevation: current.elevation,
      padding: current.padding,
      borderRadius: current.borderRadius,
      offset: current.offset,
      emptyStateHeight: current.emptyStateHeight,
      backgroundColor: current.backgroundColor,
      heightAnimationDuration: current.heightAnimationDuration,
    );
  }

  /// Short alias for current widget configuration.
  AutocompleteFieldConfiguration<T> get _config => widget.configuration;

  /// Optional async pagination configuration for current field mode.
  AutocompleteAsyncPaginationConfig<T>? get _paginationConfig =>
      _config.asyncConfig?.paginationConfig;

  /// Whether query changes should issue new async requests.
  bool get _reloadOnQueryChange =>
      _config.asyncConfig?.reloadOnQueryChange ?? true;

  /// Whether the field can receive user-triggered focus interactions.
  bool get _canRequestFocus => _config.canRequestFocus;

  /// Whether the field can mutate selection/query state through the UI.
  bool get _canMutateValue => _config.canMutateValue;

  /// Whether async remote loading is limited to a single request.
  bool get _loadOnlyOnce => _config.asyncConfig?.loadOnlyOnce ?? false;

  Object? get _loadOnlyOncePersistenceKey {
    if (_config.controller != null) {
      return _config.controller;
    }
    if (_config.focusNode != null) {
      return _config.focusNode;
    }
    if (!_loadOnlyOnce) {
      return null;
    }
    final route = ModalRoute.of(context);
    final navigatorState = context
        .findRootAncestorStateOfType<NavigatorState>();
    final scopeAnchor = route ?? navigatorState;
    if (scopeAnchor == null) {
      return null;
    }

    final asyncConfig = _config.asyncConfig;
    if (asyncConfig == null) {
      return null;
    }

    return (
      scopeAnchor,
      widget.runtimeType,
      _config.isMultiple,
      _config.decoration.labelText,
      _config.decoration.hintText,
      _config.decoration.helperText,
      asyncConfig.minQueryLength,
      asyncConfig.loadOnFocus,
      asyncConfig.reloadOnQueryChange,
      asyncConfig.searchOnEmptyQuery,
      asyncConfig.paginationConfig?.runtimeType,
    );
  }

  /// Source option list before query filtering.
  List<T> get _allOptions {
    if (_config.isAsync) {
      return _asyncOptions;
    }
    return <T>[...?_config.options];
  }

  /// Option list visible in the popup after query and config filtering.
  List<T> get _visibleOptions {
    final query = _activeQuery;
    if (!_shouldShowOptionsForQuery(query)) {
      return const [];
    }
    if (_config.isAsync && _isDebouncing) {
      return const [];
    }

    final allOptions = _allOptions;
    final filterConfig = _config.filterConfig;
    final shouldFilter = filterConfig?.enabled ?? !_config.isAsync;
    var options = shouldFilter
        ? applyAutocompleteFilter<T>(
            options: allOptions,
            query: query,
            getOptionLabel: _config.getOptionLabel,
            filterConfig: filterConfig,
          )
        : allOptions;

    if (!_config.selectionConfig.keepSelectedOptionsVisible) {
      options = options.where((option) => !_isOptionSelected(option)).toList();
    }
    return options;
  }

  /// Option treated as highlighted when auto-highlight is enabled.
  T? get _highlightedOption {
    if (!_config.behaviorConfig.autoHighlight || _visibleOptions.isEmpty) {
      return null;
    }
    return _visibleOptions.first;
  }

  /// Input candidate for the synthetic creatable option, if available.
  ///
  /// Returns `null` when creatable behavior is disabled or creation is not
  /// allowed by the current query/selection/configuration.
  String? get _createOptionInput => _createOptionInputFor(_controller.text);

  /// Create candidate for [text], independent of current controller contents.
  ///
  /// Submit handling relies on the text reported by the input widget because
  /// the controller can be reset by focus transitions that run before the
  /// submit callback is processed.
  String? _createOptionInputFor(String text) {
    if (!_config.isCreatable) {
      return null;
    }

    final creatable = _config.creatableConfig!;
    final rawInput = creatable.trimInput ? text.trim() : text;
    if (rawInput.length < creatable.minInputLength) {
      return null;
    }
    if (_matchesExistingOption(rawInput, _allOptions)) {
      return null;
    }
    if (_config.isMultiple &&
        _matchesExistingOption(rawInput, _selectedValues)) {
      return null;
    }
    if (!_config.isMultiple &&
        _selectedValue != null &&
        _matchesInput(_selectedValue as T, rawInput)) {
      return null;
    }
    if (creatable.shouldShowCreateOption != null &&
        !creatable.shouldShowCreateOption!(rawInput, _allOptions)) {
      return null;
    }
    return rawInput;
  }

  /// Whether the popup should be rendered for the current state.
  bool get _shouldRenderPopup {
    if (!_isOpen) {
      return false;
    }
    if (_isLoading) {
      return true;
    }
    return _visibleOptions.isNotEmpty ||
        _createOptionInput != null ||
        _shouldShowEmptyState;
  }

  /// Initializes the effective text controller.
  void _configureTextEditingController() {
    _ownsController = widget.configuration.controller == null;
    _controller = widget.configuration.controller ?? TextEditingController();
  }

  /// Initializes the effective focus node and listener.
  void _configureFocusNode() {
    _ownsFocusNode = widget.configuration.focusNode == null;
    _focusNode = widget.configuration.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  /// Initializes async controller when async mode is enabled.
  void _configureAsyncController() {
    if (!_config.isAsync) {
      return;
    }
    final pagination = _paginationConfig;
    _asyncController = AsyncOptionsController<T>(
      config: _config.asyncConfig!,
      optionsBuilderOverride: pagination == null
          ? null
          : (query) => pagination.optionsPageBuilder(
              query,
              pagination.initialPage,
              pagination.pageSize,
            ),
      onUpdate: (update) {
        if (!mounted) {
          return;
        }
        if (_reloadOnQueryChange && update.query != _normalizedActiveQuery) {
          return;
        }
        final pagination = _paginationConfig;
        setState(() {
          _isDebouncing = false;
          _asyncOptions = update.options;
          _isLoading = update.isLoading;
          if (!update.isLoading) {
            _hasLoadedAsyncOptions = true;
            _cacheLoadOnlyOnceOptions(update.options);
          }
          if (!update.isLoading && pagination != null) {
            _currentAsyncPage = pagination.initialPage;
            _hasMoreAsyncResults = _resolveHasMore(
              page: update.options,
              pagination: pagination,
            );
            _isLoadingMore = false;
          }
        });
        _syncOverlayVisibility();
      },
    );
  }

  /// Replaces controller when external controller reference changes.
  void _replaceController(TextEditingController? oldController) {
    if (_ownsController) {
      _controller.dispose();
    }
    _configureTextEditingController();
    _syncSelectionFromConfiguration(resetText: true);
  }

  /// Replaces focus node when external focus-node reference changes.
  void _replaceFocusNode(FocusNode? oldFocusNode) {
    _focusNode.removeListener(_handleFocusChange);
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    _configureFocusNode();
  }

  /// Synchronizes local selected state from parent configuration.
  ///
  /// When [resetText] is `true`, input text is normalized to match selected
  /// state according to mode-specific behavior.
  void _syncSelectionFromConfiguration({bool resetText = false}) {
    if (_config.isMultiple) {
      _selectedValues = _resolveConfiguredValues(_config.values ?? const []);
      _suppressSelectedLabelQuery = false;
      if (resetText && _config.behaviorConfig.clearInputOnSelect) {
        _controller.clear();
      }
      return;
    }

    _selectedValue = _config.value == null
        ? null
        : _resolveConfiguredSingleValue(_config.value as T);
    if (_selectedValue == null) {
      _suppressSelectedLabelQuery = false;
      if (resetText) {
        _controller.clear();
      }
      return;
    }
    if (resetText || _controller.text.isEmpty || !_focusNode.hasFocus) {
      _controller.text = _config.getOptionLabel(_selectedValue as T);
    }
  }

  /// Handles focus transitions and open/close behavior.
  void _handleFocusChange() {
    if (!mounted) {
      return;
    }

    if (_focusNode.hasFocus) {
      if (!_canMutateValue) {
        _pendingOpenOnFocus = false;
        _closePopup();
        setState(() {});
        return;
      }
      _armSelectedLabelQuerySuppression();
      if (_shouldLoadAsyncOnFocus) {
        _requestAsyncOptions(immediate: true);
      }
      if (_pendingOpenOnFocus ||
          (_config.behaviorConfig.openOnFocus && !_suppressOpenOnFocus)) {
        _syncOverlayVisibility(forceOpen: true);
      }
      _pendingOpenOnFocus = false;
      _suppressOpenOnFocus = false;
    } else {
      _pendingOpenOnFocus = false;
      _suppressSelectedLabelQuery = false;
      if (_config.behaviorConfig.clearOnBlur) {
        _clearQueryOnBlur();
      }
      _closePopup();
    }
    setState(() {});
  }

  /// Handles query text changes from the input widget.
  void _handleInputChanged(String value) {
    if (!_canMutateValue) {
      return;
    }
    _suppressSelectedLabelQuery = false;
    _suppressOpenOnFocus = false;
    if (_config.isAsync) {
      _requestAsyncOptions();
    }
    _syncOverlayVisibility(forceOpen: _focusNode.hasFocus);
    setState(() {});
  }

  /// Handles direct taps on the field while preserving focused reopen flows.
  void _handleFieldTap() {
    if (!_canMutateValue) {
      return;
    }
    _suppressOpenOnFocus = false;
    final hadFocus = _focusNode.hasFocus;
    if (!hadFocus && _canRequestFocus) {
      _pendingOpenOnFocus = true;
      _focusNode.requestFocus();
    }
    _armSelectedLabelQuerySuppression();
    if (hadFocus && _shouldLoadAsyncOnFocus) {
      _requestAsyncOptions(immediate: true);
    }
    if (hadFocus) {
      _syncOverlayVisibility(forceOpen: true);
    }
    setState(() {});
  }

  /// Clears query and selection according to current mode.
  ///
  /// Side effects:
  /// - emits `onChanged`/`onValuesChanged`;
  /// - may trigger async reload on focused async fields;
  /// - re-evaluates popup visibility.
  void _clearField() {
    if (!_canMutateValue) {
      return;
    }
    _suppressOpenOnFocus = false;
    if (_config.isMultiple) {
      setState(() {
        _selectedValues = <T>[];
        _controller.clear();
      });
      _config.onValuesChanged?.call(const []);
    } else {
      setState(() {
        _selectedValue = null;
        _suppressSelectedLabelQuery = false;
        _controller.clear();
      });
      _config.onChanged?.call(null);
    }

    if (_config.isAsync && _focusNode.hasFocus) {
      _requestAsyncOptions(immediate: true);
    }
    _syncOverlayVisibility(forceOpen: _focusNode.hasFocus);
  }

  /// Requests async options for the current query.
  ///
  /// Respects [AutocompleteAsyncConfig.minQueryLength],
  /// [AutocompleteAsyncConfig.loadOnFocus],
  /// [AutocompleteAsyncConfig.searchOnEmptyQuery], and debounce settings.
  void _requestAsyncOptions({bool immediate = false}) {
    if (!_canMutateValue) {
      return;
    }
    final query = _normalizedActiveQuery;
    final asyncConfig = _config.asyncConfig!;

    if (_loadOnlyOnce &&
        (_hasRequestedAsyncOptionsOnce || _isLoading || _isDebouncing)) {
      return;
    }

    if (immediate && asyncConfig.loadOnFocus && !_reloadOnQueryChange) {
      _hasTriggeredFocusBootstrapLoad = true;
    }
    _paginationRequestId += 1;
    _isLoadingMore = false;

    if (!_reloadOnQueryChange &&
        (_hasLoadedAsyncOptions || _isLoading || _isDebouncing)) {
      return;
    }

    final meetsMinimum = query.length >= asyncConfig.minQueryLength;
    final allowEmptyQueryLoad =
        query.isEmpty &&
        (asyncConfig.searchOnEmptyQuery ||
            (immediate && asyncConfig.loadOnFocus));
    if (!meetsMinimum && !allowEmptyQueryLoad) {
      _asyncController?.cancel();
      setState(() {
        if (_reloadOnQueryChange || !_hasLoadedAsyncOptions) {
          _asyncOptions = const [];
        }
        _isLoading = false;
        _isDebouncing = false;
        if (_reloadOnQueryChange || !_hasLoadedAsyncOptions) {
          _resetAsyncPaginationState();
        }
      });
      return;
    }

    final shouldDebounce =
        !immediate && asyncConfig.debounceDuration > Duration.zero;
    setState(() {
      _isDebouncing = shouldDebounce;
      _hasMoreAsyncResults = false;
      if (!shouldDebounce && !asyncConfig.retainPreviousOptionsWhileLoading) {
        _asyncOptions = const [];
      }
    });

    _hasRequestedAsyncOptionsOnce = true;
    _asyncController?.request(
      query,
      currentOptions: _asyncOptions,
      immediate: immediate,
    );
  }

  /// Selects [option], with optional toggle behavior for already-selected rows.
  void _selectOption(T option) {
    if (!_canMutateValue) {
      return;
    }
    if (_config.behaviorConfig.toggleSelectionOnTap &&
        _isOptionSelected(option)) {
      _deselectOption(option);
      return;
    }

    if (_config.isMultiple) {
      final nextValues = [..._selectedValues, option];
      setState(() {
        _selectedValues = nextValues;
        if (_config.behaviorConfig.clearInputOnSelect) {
          _controller.clear();
        }
      });
      _config.onValuesChanged?.call(List<T>.unmodifiable(nextValues));
    } else {
      setState(() {
        _selectedValue = option;
        if (_config.behaviorConfig.clearInputOnSelect) {
          _suppressSelectedLabelQuery = false;
          _controller.clear();
        } else {
          _controller.text = _config.getOptionLabel(option);
          _armSelectedLabelQuerySuppression();
        }
      });
      _config.onChanged?.call(option);
      if (_config.behaviorConfig.clearSelectionOnSelect) {
        _resetTransientSelection();
      }
    }

    _afterSelection();
  }

  /// Drops a reported single selection so the field returns to an empty state.
  ///
  /// Side effects:
  /// - clears local selected state and input text;
  /// - resets hosting form state without emitting another selection event.
  void _resetTransientSelection() {
    setState(() {
      _selectedValue = null;
      _suppressSelectedLabelQuery = false;
      _controller.clear();
    });
    _config.resetFormValue?.call();
  }

  /// Handles keyboard submit actions from the internal text field.
  ///
  /// When [AutocompleteCreatableConfig.createOnSubmit] is enabled, the
  /// submitted text runs through the same create flow as the popup create row.
  /// The configured `onSubmitted` callback always runs afterwards, whether or
  /// not a value was created.
  void _handleSubmitted(String value) {
    final creatable = _config.creatableConfig;
    if (creatable != null && creatable.createOnSubmit && _canMutateValue) {
      _handleCreateOption(value);
    }
    _config.onSubmitted?.call(value);
  }

  /// Creates and selects a synthetic option from the current query.
  ///
  /// Pass [submittedText] to create from text reported by a submit action
  /// instead of the live controller value.
  void _handleCreateOption([String? submittedText]) {
    if (!_canMutateValue) {
      return;
    }
    final input = submittedText == null
        ? _createOptionInput
        : _createOptionInputFor(submittedText);
    if (input == null) {
      return;
    }

    final creatable = _config.creatableConfig as AutocompleteCreatableConfig<T>;
    final created = creatable.createOption(input);

    if (_config.isMultiple && _isOptionSelected(created)) {
      return;
    }

    _selectOption(created);
    if (creatable.clearInputOnCreate ||
        _config.behaviorConfig.clearSelectionOnSelect) {
      _controller.clear();
    } else if (!_config.isMultiple) {
      _controller.text = _config.getOptionLabel(created);
    }
    setState(() {});
  }

  /// Applies post-selection focus/open behavior.
  void _afterSelection() {
    final shouldClose =
        _config.behaviorConfig.closeOnSelect &&
        !_config.behaviorConfig.disableCloseOnSelect;
    if (shouldClose) {
      _suppressOpenOnFocus = true;
      _closePopup();
    } else {
      _openPopup();
    }

    if (_config.behaviorConfig.blurOnSelect) {
      _focusNode.unfocus();
    } else if (_canRequestFocus) {
      _focusNode.requestFocus();
    }
    if (!shouldClose) {
      _syncOverlayVisibility();
      _schedulePopupKeepOpenAfterSelection();
    }
  }

  void _schedulePopupKeepOpenAfterSelection() {
    if (_config.behaviorConfig.blurOnSelect) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_canMutateValue || !_canRequestFocus) {
        return;
      }
      _focusNode.requestFocus();
      _syncOverlayVisibility(forceOpen: true);
    });
  }

  /// Deselects [option] from the current selection set.
  void _deselectOption(T option) {
    if (!_canMutateValue) {
      return;
    }
    if (_config.isMultiple) {
      if (_isFixedChip(option)) {
        return;
      }
      final nextValues = _selectedValues
          .where((item) => !_isEqual(item, option))
          .toList(growable: false);
      setState(() {
        _selectedValues = nextValues;
        if (_config.behaviorConfig.clearInputOnSelect) {
          _controller.clear();
        }
      });
      _config.onValuesChanged?.call(List<T>.unmodifiable(nextValues));
    } else {
      setState(() {
        _selectedValue = null;
        _suppressSelectedLabelQuery = false;
        _controller.clear();
      });
      _config.onChanged?.call(null);
    }
    _afterSelection();
  }

  /// Removes [value] via chip delete interactions.
  void _removeValue(T value) {
    if (!_canMutateValue) {
      return;
    }
    if (_isFixedChip(value)) {
      return;
    }
    final nextValues = _selectedValues
        .where((item) => !_isEqual(item, value))
        .toList(growable: false);
    setState(() {
      _selectedValues = nextValues;
    });
    _config.onValuesChanged?.call(nextValues);
  }

  /// Handles taps outside the field/popup region.
  void _handleTapOutside() {
    if (_focusNode.hasFocus) {
      _focusNode.unfocus();
    } else {
      _closePopup();
    }
  }

  /// Opens or closes popup based on current state predicates.
  void _syncOverlayVisibility({bool forceOpen = false}) {
    if (!_canMutateValue) {
      _closePopup();
      return;
    }
    final shouldOpen =
        (forceOpen || _focusNode.hasFocus) &&
        (_isLoading ||
            _isLoadingMore ||
            _visibleOptions.isNotEmpty ||
            _createOptionInput != null ||
            _shouldShowEmptyState);
    if (shouldOpen) {
      _openPopup();
    } else {
      _closePopup();
    }
  }

  /// Whether empty state should be rendered for the current query/state.
  bool get _shouldShowEmptyState {
    if (_isLoading) {
      return false;
    }
    if (_isDebouncing) {
      return false;
    }
    final query = _activeQuery;
    if (!_shouldShowOptionsForQuery(query)) {
      return false;
    }
    if (_visibleOptions.isNotEmpty || _createOptionInput != null) {
      return false;
    }
    if (!_config.isAsync) {
      return true;
    }
    final asyncConfig = _config.asyncConfig!;
    final normalizedQuery = _normalizeAsyncQuery(query);
    final meetsMinimum = normalizedQuery.length >= asyncConfig.minQueryLength;
    final allowEmptyQueryLoad =
        normalizedQuery.isEmpty &&
        (asyncConfig.searchOnEmptyQuery || asyncConfig.loadOnFocus);
    if (meetsMinimum || allowEmptyQueryLoad) {
      return true;
    }

    // Allow a guidance empty state (for example, "Type to search") before
    // async query requirements are met, but only when the user provided a
    // custom empty builder.
    return _config.renderingConfig?.emptyBuilder != null;
  }

  /// Opens popup overlay if closed.
  void _openPopup() {
    if (_isOpen) {
      return;
    }
    _overlayController.show();
    setState(() {
      _isOpen = true;
    });
  }

  /// Closes popup overlay if open.
  void _closePopup() {
    if (!_isOpen) {
      return;
    }
    _overlayController.hide();
    setState(() {
      _isOpen = false;
      _lastPopupPlacement = null;
    });
  }

  /// Whether options should be shown for [query].
  bool _shouldShowOptionsForQuery(String query) {
    if (_config.behaviorConfig.showOptionsOnEmptyInput) {
      return true;
    }
    return query.trim().isNotEmpty;
  }

  /// Returns whether [option] is currently selected.
  bool _isOptionSelected(T option) {
    if (_config.isMultiple) {
      return _selectedValues.any((selected) => _isEqual(option, selected));
    }
    return _selectedValue != null && _isEqual(option, _selectedValue as T);
  }

  /// Returns whether [input] matches any option in [options].
  bool _matchesExistingOption(String input, List<T> options) {
    return options.any((option) => _matchesInput(option, input));
  }

  /// Returns whether [option] label matches [input] per creatable config.
  bool _matchesInput(T option, String input) {
    final creatable = _config.creatableConfig;
    if (creatable?.optionMatchesInput case final matcher?) {
      return matcher(input, option, _config.getOptionLabel);
    }

    final shouldTrim = creatable?.trimInput ?? true;
    final isCaseSensitive = creatable?.caseSensitive ?? false;
    final normalizedInput = shouldTrim ? input.trim() : input;
    final optionLabel = _config.getOptionLabel(option);
    String transform(String value) {
      final trimmed = shouldTrim ? value.trim() : value;
      return isCaseSensitive ? trimmed : trimmed.toLowerCase();
    }

    return transform(optionLabel) == transform(normalizedInput);
  }

  /// Compares two options with custom equality when provided.
  bool _isEqual(T option, T value) {
    return _config.isOptionEqualToValue?.call(option, value) ?? option == value;
  }

  /// Resolves a configured single value against the current options list.
  ///
  /// This allows initial external values to reuse an in-list option instance
  /// (for selection visuals) even when models do not override `==`.
  T _resolveConfiguredSingleValue(T value) {
    final options = _allOptions;
    if (options.isEmpty) {
      return value;
    }

    for (final option in options) {
      if (_isEqual(option, value)) {
        return option;
      }
    }

    if (_config.isOptionEqualToValue != null) {
      return value;
    }

    final selectedLabel = _config.getOptionLabel(value);
    for (final option in options) {
      if (_config.getOptionLabel(option) == selectedLabel) {
        return option;
      }
    }
    return value;
  }

  /// Resolves configured multiple values against the current options list.
  List<T> _resolveConfiguredValues(List<T> values) {
    if (values.isEmpty) {
      return <T>[];
    }

    final remainingOptions = List<T>.from(_allOptions);
    final resolved = <T>[];
    for (final value in values) {
      final equalityMatchIndex = remainingOptions.indexWhere(
        (option) => _isEqual(option, value),
      );
      if (equalityMatchIndex >= 0) {
        resolved.add(remainingOptions.removeAt(equalityMatchIndex));
        continue;
      }

      if (_config.isOptionEqualToValue == null) {
        final selectedLabel = _config.getOptionLabel(value);
        final labelMatchIndex = remainingOptions.indexWhere(
          (option) => _config.getOptionLabel(option) == selectedLabel,
        );
        if (labelMatchIndex >= 0) {
          resolved.add(remainingOptions.removeAt(labelMatchIndex));
          continue;
        }
      }

      resolved.add(value);
    }
    return resolved;
  }

  /// Returns whether [value] is configured as a non-removable fixed chip.
  bool _isFixedChip(T value) {
    final chipConfig = _config.chipConfig;
    if (chipConfig == null) {
      return false;
    }
    return chipConfig.fixedValues.any((item) => _isEqual(item, value));
  }

  /// Clears/normalizes query text when the field loses focus.
  void _clearQueryOnBlur() {
    if (_config.isMultiple || _selectedValue == null) {
      _controller.clear();
      return;
    }
    _controller.text = _config.getOptionLabel(_selectedValue as T);
  }

  /// Measures rendered field width for popup alignment.
  void _measureFieldWidth() {
    final context = _fieldKey.currentContext;
    if (context == null) {
      return;
    }
    final renderBox = context.findRenderObject() as RenderBox?;
    final width = renderBox?.size.width;
    if (width != null && width != _fieldWidth && mounted) {
      setState(() {
        _fieldWidth = width;
      });
    }
  }

  /// Refreshes popup placement after layout settles from metric changes.
  void _schedulePopupRefresh() {
    if (_hasScheduledPopupRefresh) {
      return;
    }
    _hasScheduledPopupRefresh = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hasScheduledPopupRefresh = false;
      if (!mounted || !_isOpen) {
        return;
      }
      _measureFieldWidth();
      setState(() {});
    });
  }

  /// Resolves field bounds in overlay coordinate space.
  Rect? _resolveTargetRect(BuildContext overlayContext) {
    final fieldContext = _fieldKey.currentContext;
    if (fieldContext == null) {
      return null;
    }

    final overlayRenderObject = Overlay.of(overlayContext).context
        .findRenderObject();
    final fieldRenderObject = fieldContext.findRenderObject();
    if (overlayRenderObject is! RenderBox || fieldRenderObject is! RenderBox) {
      return null;
    }

    final origin = fieldRenderObject.localToGlobal(
      Offset.zero,
      ancestor: overlayRenderObject,
    );
    return origin & fieldRenderObject.size;
  }

  /// Computes popup placement while honoring viewport and keyboard insets.
  ///
  /// Returns `null` when no usable space exists above or below the field.
  _PopupPlacement? _resolvePopupPlacement({
    required BuildContext overlayContext,
    required Rect targetRect,
    required double? configuredWidth,
  }) {
    final overlayRenderObject = Overlay.of(overlayContext).context
        .findRenderObject();
    if (overlayRenderObject is! RenderBox) {
      return null;
    }

    final overlayHeight = overlayRenderObject.size.height;
    final view = View.of(context);
    final devicePixelRatio = view.devicePixelRatio;
    const viewportMargin = 4.0;
    final safeTop = (view.padding.top / devicePixelRatio) + viewportMargin;
    final safeBottom =
        overlayHeight -
        (view.viewInsets.bottom / devicePixelRatio) -
        viewportMargin;
    if (safeBottom <= safeTop) {
      return null;
    }

    final popupWidth =
        configuredWidth ??
        targetRect.width.clamp(0, overlayRenderObject.size.width).toDouble();
    final maxAllowedWidth =
        (overlayRenderObject.size.width - (viewportMargin * 2))
            .clamp(0, double.infinity)
            .toDouble();
    final width = popupWidth.clamp(0, maxAllowedWidth).toDouble();
    if (width <= 0) {
      return null;
    }

    final requestedMaxHeight = _config.popupConfig.maxHeight;
    final verticalGap = _config.popupConfig.offset.dy.abs();
    final belowStart = targetRect.bottom + verticalGap;
    final aboveEnd = targetRect.top - verticalGap;
    final availableBelow = (safeBottom - belowStart).clamp(0, double.infinity);
    final availableAbove = (aboveEnd - safeTop).clamp(0, double.infinity);

    final prefersBelow =
        availableBelow >= requestedMaxHeight ||
        availableBelow >= availableAbove;
    final availableOnSide = (prefersBelow ? availableBelow : availableAbove)
        .toDouble();
    final maxHeight = requestedMaxHeight.clamp(0, availableOnSide).toDouble();
    if (maxHeight <= 0) {
      return null;
    }

    final requestedLeft = targetRect.left + _config.popupConfig.offset.dx;
    final maxLeft = overlayRenderObject.size.width - viewportMargin - width;
    final clampedLeft = requestedLeft
        .clamp(
          viewportMargin,
          maxLeft < viewportMargin ? viewportMargin : maxLeft,
        )
        .toDouble();

    return _PopupPlacement(
      followerAnchor: prefersBelow ? Alignment.topLeft : Alignment.bottomLeft,
      targetAnchor: prefersBelow ? Alignment.bottomLeft : Alignment.topLeft,
      horizontalOffset: clampedLeft - targetRect.left,
      verticalOffset: prefersBelow ? verticalGap : -verticalGap,
      width: width,
      maxHeight: maxHeight,
    );
  }

  /// Detects whether parent-provided selection changed externally.
  bool _didExternalSelectionChange(
    AutocompleteFieldConfiguration<T> oldConfiguration,
  ) {
    if (_config.isMultiple) {
      return !_listEquals(
        oldConfiguration.values ?? const [],
        _config.values ?? const [],
      );
    }
    final previous = oldConfiguration.value;
    final current = _config.value;
    if (previous == null || current == null) {
      return previous != current;
    }
    return !_isEqual(previous, current);
  }

  /// List equality using configured option equality semantics.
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

  /// Builds clear button when enabled and content exists.
  Widget? _buildClearButton() {
    if (!_config.clearButtonConfig.enabled ||
        !_canMutateValue ||
        !_hasContentToClear) {
      return null;
    }

    if (_config.clearButtonConfig.widgetBuilder != null) {
      return _config.clearButtonConfig.widgetBuilder!(_clearField);
    }

    return IconButton(
      key: const ValueKey<String>('autocomplete-clear-button'),
      tooltip: _config.clearButtonConfig.tooltip,
      onPressed: _clearField,
      icon: _config.clearButtonConfig.icon,
    );
  }

  /// Builds dropdown indicator button when enabled.
  Widget? _buildDropdownButton() {
    if (!_config.dropdownButtonConfig.enabled || !_config.enabled) {
      return null;
    }

    final onPressed = _canMutateValue ? _handleDropdownButtonPressed : null;

    if (_config.dropdownButtonConfig.iconBuilder != null) {
      return _config.dropdownButtonConfig.iconBuilder!(onPressed, _isOpen);
    }

    return IconButton(
      key: const ValueKey<String>('autocomplete-dropdown-button'),
      tooltip: _config.dropdownButtonConfig.tooltip,
      onPressed: onPressed,
      icon: _isOpen
          ? _config.dropdownButtonConfig.openIcon
          : _config.dropdownButtonConfig.closedIcon,
    );
  }

  /// Builds trailing action container with clear/dropdown buttons.
  Widget? _buildTrailingButtons() {
    final clearButton = _buildClearButton();
    final dropdownButton = _buildDropdownButton();
    if (clearButton == null && dropdownButton == null) {
      return null;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (clearButton != null) clearButton,
        if (dropdownButton != null) dropdownButton,
      ],
    );
  }

  /// Whether there is visible content that can be cleared.
  bool get _hasContentToClear {
    if (_controller.text.isNotEmpty) {
      return true;
    }
    if (_config.isMultiple) {
      return _selectedValues.isNotEmpty;
    }
    return _selectedValue != null;
  }

  /// Handles dropdown indicator button presses.
  void _handleDropdownButtonPressed() {
    if (!_canMutateValue) {
      return;
    }
    _suppressOpenOnFocus = false;
    final hadFocus = _focusNode.hasFocus;
    if (!hadFocus) {
      _pendingOpenOnFocus = true;
      _focusNode.requestFocus();
    }
    _armSelectedLabelQuerySuppression();

    if (hadFocus && _shouldLoadAsyncOnFocus) {
      _requestAsyncOptions(immediate: true);
    }

    if (hadFocus) {
      _openPopup();
      _syncOverlayVisibility(forceOpen: true);
    }
  }

  bool get _shouldLoadAsyncOnFocus {
    if (!_config.isAsync) {
      return false;
    }
    if (!_config.asyncConfig!.loadOnFocus ||
        _normalizedActiveQuery.isNotEmpty) {
      return false;
    }
    if (_loadOnlyOnce && _hasRequestedAsyncOptionsOnce) {
      return false;
    }
    if (!_reloadOnQueryChange && (_isLoading || _isDebouncing)) {
      return false;
    }
    if (!_reloadOnQueryChange && _hasTriggeredFocusBootstrapLoad) {
      return false;
    }
    if (!_reloadOnQueryChange && _hasLoadedAsyncOptions) {
      return false;
    }
    return !_hasLoadedAsyncOptions || _asyncOptions.isEmpty;
  }

  void _handlePopupReachedEnd() {
    if (!_config.isAsync ||
        _paginationConfig == null ||
        _isLoading ||
        _isLoadingMore ||
        _isDebouncing ||
        !_hasMoreAsyncResults) {
      return;
    }
    _loadNextAsyncPage();
  }

  Future<void> _loadNextAsyncPage() async {
    final pagination = _paginationConfig;
    if (pagination == null) {
      return;
    }

    final query = _normalizedActiveQuery;
    final nextPage = _currentAsyncPage + 1;
    final requestId = ++_paginationRequestId;
    setState(() {
      _isLoadingMore = true;
    });

    try {
      final nextItems = await pagination.optionsPageBuilder(
        query,
        nextPage,
        pagination.pageSize,
      );
      if (!mounted ||
          requestId != _paginationRequestId ||
          query != _normalizedActiveQuery) {
        return;
      }
      setState(() {
        _asyncOptions = <T>[..._asyncOptions, ...nextItems];
        _currentAsyncPage = nextPage;
        _hasMoreAsyncResults = _resolveHasMore(
          page: nextItems,
          pagination: pagination,
        );
        _isLoadingMore = false;
      });
      _syncOverlayVisibility();
    } catch (_) {
      if (!mounted || requestId != _paginationRequestId) {
        return;
      }
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  bool _resolveHasMore({
    required List<T> page,
    required AutocompleteAsyncPaginationConfig<T> pagination,
  }) {
    if (pagination.hasMore != null) {
      return pagination.hasMore!(page);
    }
    return page.length >= pagination.pageSize;
  }

  void _resetAsyncPaginationState() {
    _currentAsyncPage = _paginationConfig?.initialPage ?? 0;
    _hasMoreAsyncResults = false;
    _isLoadingMore = false;
    _paginationRequestId += 1;
  }

  void _restoreLoadOnlyOnceCacheIfAvailable() {
    if (!_loadOnlyOnce) {
      return;
    }
    final cacheKey = _loadOnlyOncePersistenceKey;
    if (cacheKey == null) {
      return;
    }
    final cached = _loadOnlyOnceOptionsCache[cacheKey];
    if (cached == null) {
      return;
    }
    _asyncOptions = cached.cast<T>();
    _hasLoadedAsyncOptions = true;
    _hasRequestedAsyncOptionsOnce = true;
  }

  void _cacheLoadOnlyOnceOptions(List<T> options) {
    if (!_loadOnlyOnce) {
      return;
    }
    final cacheKey = _loadOnlyOncePersistenceKey;
    if (cacheKey == null) {
      return;
    }
    _loadOnlyOnceOptionsCache[cacheKey] = List<Object?>.from(options);
  }

  /// Normalizes async input before request eligibility checks.
  ///
  /// Whitespace-only input is treated as an empty query.
  String _normalizeAsyncQuery(String query) => query.trim();

  /// Current effective async query after selected-label suppression.
  String get _normalizedActiveQuery => _normalizeAsyncQuery(_activeQuery);

  /// Query used for popup filtering and highlighting.
  String get _activeQuery {
    if (!_suppressSelectedLabelQuery ||
        _config.isMultiple ||
        _selectedValue == null) {
      return _controller.text;
    }
    final selectedLabel = _config.getOptionLabel(_selectedValue as T);
    return _controller.text == selectedLabel ? '' : _controller.text;
  }

  /// Marks selected-label text as non-filter query when reopening single mode.
  void _armSelectedLabelQuerySuppression() {
    if (_config.isMultiple || _selectedValue == null) {
      _suppressSelectedLabelQuery = false;
      return;
    }
    final selectedLabel = _config.getOptionLabel(_selectedValue as T);
    _suppressSelectedLabelQuery = _controller.text == selectedLabel;
  }
}
