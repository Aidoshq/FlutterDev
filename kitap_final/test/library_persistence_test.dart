import 'package:flutter_test/flutter_test.dart';

import 'package:kitap_final/features/catalogue/domain/book.dart';
import 'package:kitap_final/features/library/data/fake_library_repository.dart';
import 'package:kitap_final/features/library/domain/library_entry.dart';

class MemoryStore implements LibraryLocalStore {
  String? value;
  final positions = <int, double>{};
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String next) async {
    value = next;
  }

  @override
  Future<double?> readerProgress(int ebookId) async => positions[ebookId];
}

const book = Book(
  id: 'test',
  title: 'Pride and Prejudice',
  author: 'Jane Austen',
  pages: 100,
  gutenbergId: 1342,
  genre: 'Romance',
);

void main() {
  test('Saved book survives repository recreation', () async {
    final store = MemoryStore();
    await FakeLibraryRepository(store: store)
        .addEntry(const LibraryEntry(book: book));
    final entries = await FakeLibraryRepository(store: store).getEntries();
    expect(entries.single.book.title, book.title);
    expect(entries.single.book.genre, 'Romance');
    expect(entries.single.pagesRead, 0);
  });
  test('Reader progress restores after restart', () async {
    final store = MemoryStore();
    await FakeLibraryRepository(store: store)
        .addEntry(const LibraryEntry(book: book));
    store.positions[1342] = .35;
    final entries = await FakeLibraryRepository(store: store).getEntries();
    expect(entries.single.pagesRead, 35);
    expect(entries.single.isFinished, false);
  });
  test('Last page marks the book as finished', () async {
    final store = MemoryStore();
    final repo = FakeLibraryRepository(store: store);
    await repo.addEntry(const LibraryEntry(book: book));
    store.positions[1342] = 1;
    expect((await repo.getEntries()).single.isFinished, true);
  });
  test('Manual progress persists until reader changes position', () async {
    final store = MemoryStore();
    final repo = FakeLibraryRepository(store: store);
    await repo.addEntry(const LibraryEntry(book: book));
    store.positions[1342] = .25;
    await repo.getEntries();
    await repo.updateEntry(const LibraryEntry(book: book, pagesRead: 80));
    expect(
      (await FakeLibraryRepository(store: store).getEntries()).single.pagesRead,
      80,
    );
    store.positions[1342] = .5;
    expect((await repo.getEntries()).single.pagesRead, 50);
  });
  test('Duplicate prevention and deleted book stays deleted', () async {
    final store = MemoryStore();
    final repo = FakeLibraryRepository(store: store);
    await repo.addEntry(const LibraryEntry(book: book));
    await repo.addEntry(const LibraryEntry(book: book));
    expect((await repo.getEntries()).length, 1);
    store.positions[1342] = .5;
    await repo.deleteEntry(book.id);
    expect(await FakeLibraryRepository(store: store).getEntries(), isEmpty);
  });
}
