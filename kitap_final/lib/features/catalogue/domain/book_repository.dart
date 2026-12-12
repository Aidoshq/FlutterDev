import 'book.dart';

abstract class BookRepository {
  Future<List<Book>> getBooks();
}

/// Optional pagination contract. Existing single-page repositories still work.
abstract class PagedBookRepository implements BookRepository {
  bool get hasMore;
  bool get isStale;
  DateTime? get cacheUpdatedAt;
  Future<List<Book>> getNextPage();
}

/// Optional explanation for a cached catalogue after a failed refresh.
abstract interface class CatalogueFailureSource implements BookRepository {
  String? get refreshError;
}
