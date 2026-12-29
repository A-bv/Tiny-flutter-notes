import 'dart:async';

import 'package:field_notes/data/services/connectivity_service.dart';
import 'package:field_notes/data/services/database_service.dart';
import 'package:field_notes/data/services/note_api.dart';
import 'package:field_notes/domain/models/note.dart';
import 'package:uuid/uuid.dart';

/// The single source of truth for notes and the offline-first brain of
/// the app.
///
/// The UI reads the notes from [watchNotes] and the latest failure from
/// [syncErrors]. The local database is where notes live. Writes save
/// locally first, then sync when the device is online.
class NoteRepository {
  /// Creates the repository over the on-device [database], [api], and
  /// [connectivity] signal.
  NoteRepository({
    required DatabaseService database,
    required NoteApi api,
    required ConnectivityService connectivity,
    Duration retryDelay = const Duration(seconds: 30),
  }) : _db = database,
       _api = api,
       _connectivity = connectivity,
       _retryDelay = retryDelay {
    _connectivitySub = _connectivity.onStatusChange.listen((online) {
      if (online) unawaited(syncPending());
    });
    // Sync at startup too: this restores notes after a reinstall without
    // waiting for a user action.
    if (_connectivity.isOnline) unawaited(syncPending());
  }

  final DatabaseService _db;
  final NoteApi _api;
  final ConnectivityService _connectivity;
  final Uuid _uuid = const Uuid();

  /// How long to wait before retrying a pass that failed while online.
  /// Injectable so tests can drive the retry without a real-time wait.
  final Duration _retryDelay;

  StreamSubscription<bool>? _connectivitySub;
  Timer? _retryTimer;
  Future<void> _syncQueue = Future<void>.value();
  final StreamController<String?> _syncErrors =
      StreamController<String?>.broadcast();

  /// Emits an error message when a sync pass fails, or `null` when one
  /// succeeds. The list screen turns this into a banner.
  Stream<String?> get syncErrors => _syncErrors.stream;

  /// Streams all notes, newest first, mapped from database rows to the
  /// shared domain [Note]. This is the only place the list reads notes
  /// from.
  Stream<List<Note>> watchNotes() {
    return _db.watchNotes().map(
      (rows) => rows
          .where((row) => row.syncStatus != SyncStatus.pendingDeletion.name)
          .map(_toDomain)
          .toList(),
    );
  }

  /// Creates a note from [text] and stores it locally as `pending`, so the
  /// list updates instantly, then kicks off a background sync when online.
  /// The upload never blocks the save.
  Future<void> createNote(String text) async {
    final body = text.trim();
    if (body.isEmpty) {
      throw ArgumentError.value(text, 'text', 'A note cannot be empty');
    }
    final note = Note(
      // A time-ordered UUID (v7): its leading bits are the creation time, so
      // ids sort in creation order. The stored createdAt has only second
      // precision, so two notes written in the same second tie on it; this id
      // then breaks the tie newest-first instead of at random (v4 would).
      id: _uuid.v7(),
      text: body,
      createdAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
    );
    await _db.upsert(_toCompanion(note));
    // Fire-and-forget: the save is done once the note is on the device;
    // the upload happens in the background so the UI never waits on it.
    if (_connectivity.isOnline) unawaited(syncPending());
  }

  /// Deletes the note with [note]'s id.
  ///
  /// Tombstones the row at once so the note leaves the list immediately,
  /// then lets the sync worker reconcile with the server. Every delete is a
  /// tombstone, even a note the server may never have received, because a
  /// DELETE of an unknown id counts as success. Once that delete goes
  /// through, no copy is left on the server to be pulled back.
  Future<void> deleteNote(Note note) async {
    await _db.upsert(
      _toCompanion(note.copyWith(syncStatus: SyncStatus.pendingDeletion)),
    );
    if (_connectivity.isOnline) unawaited(syncPending());
  }

  /// Runs one full sync pass: uploads pending notes, flushes tombstoned
  /// deletions, then pulls unknown server notes. Does nothing while
  /// offline.
  ///
  /// Passes are serialized: a call made while one is running queues a
  /// fresh pass behind it, so nothing runs twice at once and no trigger
  /// is lost when connectivity flaps.
  Future<void> syncPending() {
    final pass = _syncQueue.then((_) => _syncOnce());
    _syncQueue = pass.then((_) {}, onError: (Object _) {});
    return pass;
  }

  Future<void> _syncOnce() async {
    if (!_connectivity.isOnline) return;
    String? failure;
    try {
      // Upload each pending note on its own: one note the server refuses
      // is skipped (it stays pending for the next pass) and does not block
      // the rest, the deletions, or the pull.
      for (final row in await _db.pendingNotes(SyncStatus.pending.name)) {
        try {
          final note = _toDomain(row);
          await _api.upload(note);
          // Mark synced only while still pending: a delete may have
          // tombstoned this row mid-upload, and that tombstone must win.
          await _db.markStatus(
            row.id,
            from: SyncStatus.pending.name,
            to: SyncStatus.synced.name,
          );
        } on ApiException catch (error) {
          failure = error.message;
        }
      }
      // Flush each tombstone on its own, for the same reason.
      for (final row in await _db.pendingNotes(
        SyncStatus.pendingDeletion.name,
      )) {
        try {
          await _api.delete(row.id);
          await _db.deleteById(row.id);
        } on ApiException catch (error) {
          failure = error.message;
        }
      }
      // Pull: adopt server notes this device has never seen. Additive on
      // purpose: a deletion made elsewhere does not propagate here (that
      // needs server-side tombstones).
      final known = (await _db.allNotes()).map((row) => row.id).toSet();
      for (final note in await _api.fetchAll()) {
        if (!known.contains(note.id)) {
          await _db.upsert(_toCompanion(note));
        }
      }
    } on ApiException catch (error) {
      // Only the pull reaches here; upload and delete handle their own.
      failure = error.message;
    } on Object {
      // Anything unexpected (a database fault, a bug) must not become an
      // uncaught async error. Surface a generic message and retry later.
      failure = 'Sync failed. It will try again soon.';
    }
    _report(failure);
  }

  void _report(String? message) {
    // A pass can finish after dispose(): bail out so a late failure neither
    // touches the closed error stream nor arms a retry, which would otherwise
    // run a sync on a closed database. isClosed is the disposed marker.
    if (_syncErrors.isClosed) return;
    _syncErrors.add(message);
    // A pass that fails while the device stays online would otherwise never
    // retry: no reconnection and no new write is coming to trigger one. Arm a
    // single delayed retry; the next pass clears it on success or re-arms it
    // while the server is still down. Cancelled first so retries never stack.
    _retryTimer?.cancel();
    if (message != null && _connectivity.isOnline) {
      _retryTimer = Timer(_retryDelay, () => unawaited(syncPending()));
    }
  }

  /// Cancels the connectivity subscription, any pending retry, and closes the
  /// error stream. Called when the owning provider is disposed.
  void dispose() {
    _retryTimer?.cancel();
    unawaited(_connectivitySub?.cancel());
    unawaited(_syncErrors.close());
  }

  Note _toDomain(LocalNote row) {
    return Note(
      id: row.id,
      text: row.body,
      createdAt: row.createdAt,
      syncStatus:
          SyncStatus.values.asNameMap()[row.syncStatus] ?? SyncStatus.pending,
    );
  }

  LocalNotesCompanion _toCompanion(Note note) {
    return LocalNotesCompanion.insert(
      id: note.id,
      body: note.text,
      createdAt: note.createdAt,
      syncStatus: note.syncStatus.name,
    );
  }
}
