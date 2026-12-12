import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../domain/book.dart';
import '../domain/book_repository.dart';

enum CatalogueState { loading, empty, error, content }

class CatalogueModel extends ChangeNotifier {
  CatalogueModel(this.repository);
  final BookRepository repository;
  List<Book> books = [];
  CatalogueState state = CatalogueState.loading;
  bool _disposed = false;
  bool _loading = false;
  bool loadingMore = false;
  String? pageError;
  String? loadError;

  String? get refreshError {
    final source = repository;
    return source is CatalogueFailureSource ? source.refreshError : null;
  }

  String _errorMessage(Object error) {
    if (error is UnauthorizedException) {
      return 'Catalogue access rejected (HTTP 401). Retry.';
    }
    return error is ApiException
        ? error.message
        : 'Could not load books. Retry.';
  }

  PagedBookRepository? get _paged {
    final source = repository;
    return source is PagedBookRepository ? source : null;
  }

  bool get hasMore => _paged?.hasMore ?? false;
  bool get isStale => _paged?.isStale ?? false;
  DateTime? get cacheUpdatedAt => _paged?.cacheUpdatedAt;

  Future<void> loadBooks() async {
    if (_disposed || _loading || loadingMore) return;
    _loading = true;
    pageError = null;
    loadError = null;
    state = CatalogueState.loading;
    notifyListeners();
    try {
      final result = await repository.getBooks();
      if (_disposed) return;
      books = result;
      state = books.isEmpty ? CatalogueState.empty : CatalogueState.content;
    } catch (error) {
      if (_disposed) return;
      loadError = _errorMessage(error);
      state = CatalogueState.error;
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> loadMore() async {
    final source = _paged;
    if (_disposed ||
        _loading ||
        loadingMore ||
        source == null ||
        !source.hasMore) {
      return;
    }
    loadingMore = true;
    pageError = null;
    notifyListeners();
    try {
      final page = await source.getNextPage();
      if (_disposed) return;
      final seen = books.map((book) => book.gutenbergId ?? book.id).toSet();
      books = [
        ...books,
        ...page.where((book) => seen.add(book.gutenbergId ?? book.id)),
      ];
      state = books.isEmpty ? CatalogueState.empty : CatalogueState.content;
    } catch (error) {
      if (_disposed) return;
      pageError = _errorMessage(error);
    } finally {
      loadingMore = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
