import 'package:flutter/foundation.dart';

import '../domain/book.dart';
import '../domain/book_repository.dart';

enum CatalogueState { loading, empty, error, content }

class CatalogueModel extends ChangeNotifier {
  CatalogueModel(this.repository);

  final BookRepository repository;

  List<Book> books = [];

  CatalogueState state = CatalogueState.loading;

  bool _disposed = false;

  Future<void> loadBooks() async {
    state = CatalogueState.loading;
    notifyListeners();

    try {
      final result = await repository.getBooks();

      if (_disposed) return;

      books = result;

      state = books.isEmpty ? CatalogueState.empty : CatalogueState.content;
    } catch (error) {
      if (_disposed) return;

      state = CatalogueState.error;
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
