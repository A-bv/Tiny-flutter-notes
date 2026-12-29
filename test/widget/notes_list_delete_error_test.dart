import 'package:field_notes/data/providers.dart';
import 'package:field_notes/data/repositories/note_repository.dart';
import 'package:field_notes/data/services/connectivity_service.dart';
import 'package:field_notes/data/services/database_service.dart';
import 'package:field_notes/domain/models/note.dart';
import 'package:field_notes/ui/notes_list/notes_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Drift runs on the real event loop, so the widget is driven inside
  // runAsync and the graph is torn down before the test ends.
  testWidgets('a failed delete shows a message and keeps the note', (
    tester,
  ) async {
    final db = DatabaseService.memory();
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseServiceProvider.overrideWith((ref) => db),
            connectivityServiceProvider.overrideWith(
              (ref) => ConnectivityService(online: false),
            ),
            noteRepositoryProvider.overrideWith((ref) {
              final repo = _DeleteFailsRepo(
                database: ref.watch(databaseServiceProvider),
                api: ref.watch(noteApiProvider),
                connectivity: ref.watch(connectivityServiceProvider),
              );
              ref.onDispose(repo.dispose);
              return repo;
            }),
          ],
          child: const MaterialApp(home: NotesListView()),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(NotesListView)),
      );
      await container.read(noteRepositoryProvider).createNote('Buy milk');
      await container.read(noteRepositoryProvider).watchNotes().first;
      await tester.pump();
      expect(find.text('Buy milk'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete note'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this note?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      // Give the failing delete time to land, then render the message.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(
        find.text("Couldn't delete your note. Please try again."),
        findsOneWidget,
      );
      // The note is still on screen: a failed delete must not hide it.
      expect(find.text('Buy milk'), findsOneWidget);

      container.dispose();
      await db.close();
    });
  });
}

/// A repository whose [deleteNote] always fails, as a delete would if the
/// device write threw, so the view's failure path can be driven.
class _DeleteFailsRepo extends NoteRepository {
  _DeleteFailsRepo({
    required super.database,
    required super.api,
    required super.connectivity,
  });

  @override
  Future<void> deleteNote(Note note) async => throw Exception('disk full');
}
