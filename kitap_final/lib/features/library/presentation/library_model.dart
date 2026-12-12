import 'package:flutter/foundation.dart';

import '../../catalogue/domain/book.dart';
import '../domain/library_entry.dart';
import '../domain/library_repository.dart';

enum LibraryState { loading, empty, error, content }

class LibraryModel extends ChangeNotifier {
  LibraryModel(this.repository);

  final LibraryRepository repository;

  List<LibraryEntry> _entries = [];

  LibraryState state = LibraryState.loading;

  bool busy = false;
  bool _disposed = false;

  String? errorMessage;

  List<LibraryEntry> get entries => List.unmodifiable(_entries);

  int get totalBooks => _entries.length;

  int get finishedBooks => _entries.where((entry) => entry.isFinished).length;

  int get readingBooks => _entries
      .where((entry) => entry.pagesRead > 0 && !entry.isFinished)
      .length;

  bool contains(String bookId) {
    return _entries.any((entry) => entry.book.id == bookId);
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _updateState() {
    state = _entries.isEmpty ? LibraryState.empty : LibraryState.content;
  }

  Future<void> load() async {
    if (busy || _disposed) return;

    state = LibraryState.loading;
    errorMessage = null;
    busy = true;

    _notify();

    try {
      _entries = await repository.getEntries();

      _updateState();
    } catch (error) {
      errorMessage = 'Could not load your library.';
      state = LibraryState.error;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (busy || _disposed) return false;

    busy = true;
    errorMessage = null;

    _notify();

    try {
      await action();

      _entries = await repository.getEntries();

      _updateState();

      return true;
    } catch (error) {
      errorMessage = 'Could not save changes. Try again.';
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> addBook(Book book) {
    return _mutate(() => repository.addEntry(LibraryEntry(book: book)));
  }

  Future<bool> updateProgress(LibraryEntry entry, int pages) {
    if (pages < 0 || pages > entry.book.pages) {
      return Future.value(false);
    }

    return _mutate(
      () => repository.updateEntry(entry.copyWith(pagesRead: pages)),
    );
  }

  Future<bool> removeBook(String bookId) {
    return _mutate(() => repository.deleteEntry(bookId));
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
