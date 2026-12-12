abstract class ReaderRepository {
  Future<String> loadText();
  Future<int> loadBookmark();
  Future<void> saveBookmark(int page);
}

typedef ReaderRepositoryFactory = ReaderRepository Function(int ebookId);
