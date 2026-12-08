import 'package:flutter_autocomplete/flutter_autocomplete.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  const transientBehavior = AutocompleteBehaviorConfig(
    clearSelectionOnSelect: true,
  );

  testWidgets('clearSelectionOnSelect reports the pick and empties the field', (
    tester,
  ) async {
    final reported = <String?>[];

    await tester.pumpWidget(
      buildTestApp(
        AutocompleteField<String>.single(
          options: const ['Apple', 'Banana'],
          onChanged: reported.add,
          getOptionLabel: (option) => option,
          behaviorConfig: transientBehavior,
          decoration: const InputDecoration(labelText: 'Fruit'),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await selectPopupOption(tester, 'Apple');

    expect(reported, const ['Apple']);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    expect(findPopupSurface(), findsNothing);
  });

  testWidgets('async single mode empties the field after acting on the pick', (
    tester,
  ) async {
    final reported = <String?>[];

    await tester.pumpWidget(
      buildTestApp(
        AutocompleteField<String>.async(
          asyncConfig: AutocompleteAsyncConfig<String>(
            optionsBuilder: (query) async => const ['Apple', 'Banana'],
            debounceDuration: Duration.zero,
          ),
          onChanged: reported.add,
          getOptionLabel: (option) => option,
          behaviorConfig: transientBehavior,
          decoration: const InputDecoration(labelText: 'Fruit'),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'App');
    await tester.pumpAndSettle();
    await selectPopupOption(tester, 'Apple');

    expect(reported, const ['Apple']);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    expect(findPopupSurface(), findsNothing);
  });

  testWidgets('the same option can be picked repeatedly', (tester) async {
    final reported = <String?>[];

    await tester.pumpWidget(
      buildTestApp(
        AutocompleteField<String>.single(
          options: const ['Apple', 'Banana'],
          onChanged: reported.add,
          getOptionLabel: (option) => option,
          behaviorConfig: transientBehavior,
          decoration: const InputDecoration(labelText: 'Fruit'),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await selectPopupOption(tester, 'Apple');

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await selectPopupOption(tester, 'Apple');

    expect(reported, const ['Apple', 'Apple']);
  });

  testWidgets('form state drops the transient pick', (tester) async {
    final formKey = GlobalKey<FormState>();
    String? saved = 'untouched';

    await tester.pumpWidget(
      buildTestApp(
        Form(
          key: formKey,
          child: AutocompleteField<String>.single(
            options: const ['Apple', 'Banana'],
            getOptionLabel: (option) => option,
            behaviorConfig: transientBehavior,
            onSaved: (value) => saved = value,
            decoration: const InputDecoration(labelText: 'Fruit'),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await selectPopupOption(tester, 'Apple');

    formKey.currentState!.save();
    expect(saved, isNull);
  });

  testWidgets('selection is retained by default', (tester) async {
    final reported = <String?>[];

    await tester.pumpWidget(
      buildTestApp(
        AutocompleteField<String>.single(
          options: const ['Apple', 'Banana'],
          onChanged: reported.add,
          getOptionLabel: (option) => option,
          decoration: const InputDecoration(labelText: 'Fruit'),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await selectPopupOption(tester, 'Apple');

    expect(reported, const ['Apple']);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'Apple',
    );
  });

  testWidgets('creatable values are also reported without being retained', (
    tester,
  ) async {
    final reported = <String?>[];

    await tester.pumpWidget(
      buildTestApp(
        AutocompleteField<String>.single(
          options: const ['Apple', 'Banana'],
          onChanged: reported.add,
          getOptionLabel: (option) => option,
          behaviorConfig: transientBehavior,
          creatableConfig: const AutocompleteCreatableConfig<String>(
            createOption: _identity,
            clearInputOnCreate: false,
          ),
          decoration: const InputDecoration(labelText: 'Fruit'),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Mango');
    await tester.pumpAndSettle();
    await submitAutocompleteInput(tester);

    expect(reported, const ['Mango']);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
  });

  group('selection that closes the popup and takes focus away', () {
    testWidgets('dismissing a dialog shown in onChanged keeps it closed', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      late BuildContext hostContext;

      await tester.pumpWidget(
        buildTestApp(
          _dialogOnSelectField(
            focusNode: focusNode,
            registerContext: (context) => hostContext = context,
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(findPopupSurface(), findsOneWidget);

      await selectPopupOption(tester, 'Apple');
      expect(find.text('Loading'), findsOneWidget);
      expect(findPopupSurface(), findsNothing);

      Navigator.of(hostContext).pop();
      await tester.pumpAndSettle();

      // Focus returns to the field, but the popup the selection closed must
      // not reopen on that restored focus.
      expect(focusNode.hasFocus, isTrue);
      expect(findPopupSurface(), findsNothing);
    });

    testWidgets('tapping the field after the dialog reopens the popup', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      late BuildContext hostContext;

      await tester.pumpWidget(
        buildTestApp(
          _dialogOnSelectField(
            focusNode: focusNode,
            registerContext: (context) => hostContext = context,
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await selectPopupOption(tester, 'Apple');
      Navigator.of(hostContext).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(findPopupSurface(), findsOneWidget);
    });

    testWidgets('typing after the dialog reopens the popup', (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      late BuildContext hostContext;

      await tester.pumpWidget(
        buildTestApp(
          _dialogOnSelectField(
            focusNode: focusNode,
            registerContext: (context) => hostContext = context,
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await selectPopupOption(tester, 'Apple');
      Navigator.of(hostContext).pop();
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Ban');
      await tester.pumpAndSettle();
      expect(findPopupSurface(), findsOneWidget);
    });

    testWidgets('closeOnSelect false keeps the popup open across the dialog', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      late BuildContext hostContext;

      await tester.pumpWidget(
        buildTestApp(
          _dialogOnSelectField(
            focusNode: focusNode,
            registerContext: (context) => hostContext = context,
            behaviorConfig: const AutocompleteBehaviorConfig(
              closeOnSelect: false,
              clearInputOnSelect: true,
              toggleSelectionOnTap: false,
              clearSelectionOnSelect: true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await selectPopupOption(tester, 'Apple');
      Navigator.of(hostContext).pop();
      await tester.pumpAndSettle();

      expect(findPopupSurface(), findsOneWidget);
    });
  });
}

/// Test helper used as `createOption` for `String` creatable scenarios.
String _identity(String input) => input;

/// Builds a field whose selection callback pushes a modal loader dialog.
///
/// Reproduces the real-world flow where consumer logic runs on selection and
/// temporarily takes focus away from the field.
Widget _dialogOnSelectField({
  required FocusNode focusNode,
  required void Function(BuildContext context) registerContext,
  AutocompleteBehaviorConfig behaviorConfig = const AutocompleteBehaviorConfig(
    clearInputOnSelect: true,
    toggleSelectionOnTap: false,
    clearSelectionOnSelect: true,
  ),
}) {
  return Builder(
    builder: (context) {
      registerContext(context);
      return AutocompleteField<String>.single(
        options: const ['Apple', 'Banana'],
        focusNode: focusNode,
        getOptionLabel: (option) => option,
        behaviorConfig: behaviorConfig,
        onChanged: (value) {
          if (value == null) {
            return;
          }
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const Center(child: Text('Loading')),
          );
        },
        decoration: const InputDecoration(labelText: 'Fruit'),
      );
    },
  );
}
