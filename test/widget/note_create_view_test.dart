import 'package:field_notes/ui/note_create/note_create_view.dart';
import 'package:field_notes/ui/note_create/note_create_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records the text passed to save, without touching the repository.
class _RecordingViewModel extends NoteCreateViewModel {
  final List<String> saved = <String>[];

  @override
  AsyncValue<void> build() => const AsyncData<void>(null);

  @override
  Future<void> save(String text) async => saved.add(text);
}

/// Stays in the loading state, as if a save were in flight.
class _SavingViewModel extends NoteCreateViewModel {
  @override
  AsyncValue<void> build() => const AsyncLoading<void>();
}

void main() {
  FilledButton saveButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'));

  testWidgets('Save is disabled while the field is blank', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: NoteCreateView())),
    );
    await tester.pump();

    expect(saveButton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Buy milk');
    await tester.pump();
    expect(saveButton(tester).onPressed, isNotNull);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('Save is disabled while a save is running', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteCreateViewModelProvider.overrideWith(_SavingViewModel.new),
        ],
        child: const MaterialApp(home: NoteCreateView()),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Buy milk');
    await tester.pump();

    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('typing and tapping Save calls save with the text', (
    tester,
  ) async {
    final vm = _RecordingViewModel();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [noteCreateViewModelProvider.overrideWith(() => vm)],
        child: const MaterialApp(home: NoteCreateView()),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Buy milk');
    await tester.pump(); // let Save enable now that the field has text
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(vm.saved, ['Buy milk']);
  });

  testWidgets('a long note keeps Save on screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final vm = _RecordingViewModel();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [noteCreateViewModelProvider.overrideWith(() => vm)],
        child: const MaterialApp(home: NoteCreateView()),
      ),
    );

    final longNote = List<String>.filled(
      200,
      'a long line of note text',
    ).join('\n');
    await tester.enterText(find.byType(TextField), longNote);
    await tester.pump();

    // The field scrolls instead of overflowing, so Save stays reachable.
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(vm.saved, [longNote]);
  });

  testWidgets('the open keyboard never covers Save, upright and sideways', (
    tester,
  ) async {
    addTearDown(tester.view.reset);

    Future<void> pumpWith(Size size, double keyboard) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size
        ..viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: NoteCreateView())),
      );
      await tester.enterText(find.byType(TextField), 'Buy milk');
      await tester.pump();
    }

    // Upright: a tall phone with a tall keyboard.
    await pumpWith(const Size(390, 844), 336);
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.widgetWithText(FilledButton, 'Save')).bottom,
      lessThanOrEqualTo(844 - 336),
    );

    // Sideways on a small screen: little height, a wide keyboard.
    await pumpWith(const Size(844, 390), 240);
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.widgetWithText(FilledButton, 'Save')).bottom,
      lessThanOrEqualTo(390 - 240),
    );
  });

  testWidgets('Save survives the largest text size without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(3)),
              child: const NoteCreateView(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
  });
}
