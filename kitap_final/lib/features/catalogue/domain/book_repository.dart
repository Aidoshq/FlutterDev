import 'book.dart';

abstract class BookRepository {
  Future<List<Book>> getBooks();
}
