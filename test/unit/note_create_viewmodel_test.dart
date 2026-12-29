import 'dart:async';

import 'package:field_notes/data/providers.dart';
import 'package:field_notes/data/repositories/note_repository.dart';
import 'package:field_notes/data/services/connectivity_service.dart';
import 'package:field_notes/data/services/database_service.dart';
import 'package:field_notes/data/services/fake_note_api.dart';
import 'package:field_notes/ui/note_create/note_create_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        databaseServiceProvider.overrideWith((ref) => DatabaseService.memory()),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('starts idle in the data state', () {
    final container = makeContainer();

    final state = container.read(noteCreateViewModelProvider);

    expect(state, isA<AsyncData<void>>());
  });

  test('save stores the note and settles to data', () async {
    final container = makeContainer();

    await container.read(noteCreateViewModelProvider.notifier).save('Buy milk');

    expect(container.read(noteCreateViewModelProvider), isA<AsyncData<void>>());
    final repo = container.read(noteRepositoryProvider);
    final notes = await repo.watchNotes().first;
    expect(notes.single.text, 'Buy milk');
  });

  test('a blank save settles to AsyncError', () async {
    final container = makeContainer();

    final vm = container.read(noteCreateViewModelProvider.notifier);
    await vm.save('   ');

    final state = container.read(noteCreateViewModelProvider);
    expect(state, isA<AsyncError<void>>());
  });

  test('ignores a save while one is already running', () async {
    final container = makeContainer();
    final vm = container.read(noteCreateViewModelProvider.notifier);

    await Future.wait([vm.save('first'), vm.save('second')]);

    final repo = container.read(noteRepositoryProvider);
    expect(await repo.watchNotes().first, hasLength(1));
  });

  test('a save that finishes after the screen closes does not throw', () async {
    final gate = Completer<void>();
    final db = DatabaseService.memory();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWith((ref) {
          final repo = _GatedCreateRepo(
            gate.future,
            database: db,
            api: FakeNoteApi(),
            connectivity: ConnectivityService(online: false),
          );
          ref.onDispose(repo.dispose);
          return repo;
        }),
      ],
    );
    final vm = container.read(noteCreateViewModelProvider.notifier);

    final saving = vm.save('Buy milk'); // parks in the gated createNote
    container.dispose(); // the user left the screen mid-save
    gate.complete(); // createNote now returns, settling the save

    // Without the ref.mounted guard this throws UnmountedRefException when it
    // writes state on the disposed view model; the guard makes it a no-op.
    await expectLater(saving, completes);
  });
}

/// A repository whose [createNote] parks on a gate, so a test can hold a save
/// in flight and dispose the view model before it finishes.
class _GatedCreateRepo extends NoteRepository {
  _GatedCreateRepo(
    this._gate, {
    required super.database,
    required super.api,
    required super.connectivity,
  });

  final Future<void> _gate;

  @override
  Future<void> createNote(String text) => _gate;
}
