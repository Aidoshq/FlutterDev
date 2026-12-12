import 'library_entry.dart';

abstract class LibraryRepository {
  Future<List<LibraryEntry>> getEntries();

  Future<void> addEntry(LibraryEntry entry);

  Future<void> updateEntry(LibraryEntry entry);

  Future<void> deleteEntry(String bookId);
}
