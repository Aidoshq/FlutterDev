import '../domain/book.dart';
import '../domain/book_repository.dart';

class FakeBookRepository implements PagedBookRepository {
  FakeBookRepository({this.paged = false});
  final bool paged;
  bool _more = false;

  @override
  bool get hasMore => _more;
  @override
  bool get isStale => false;
  @override
  DateTime? get cacheUpdatedAt => null;

  @override
  Future<List<Book>> getBooks() async {
    _more = paged;
    return paged ? _books.take(3).toList() : List.of(_books);
  }

  @override
  Future<List<Book>> getNextPage() async {
    if (!_more) return [];
    _more = false;
    return _books.skip(3).toList();
  }

  static const _books = <Book>[
    Book(
      id: "5",
      title: "Pride and Prejudice",
      author: "Jane Austen",
      pages: 607,
      year: 1813,
      gutenbergId: 1342,
      genre: "Romance",
    ),
    Book(
      id: "pg11",
      title: "Alice's Adventures in Wonderland",
      author: "Lewis Carroll",
      pages: 127,
      year: 1865,
      gutenbergId: 11,
      genre: "Fantasy",
    ),
    Book(
      id: "pg84",
      title: "Frankenstein",
      author: "Mary Shelley",
      pages: 358,
      year: 1818,
      gutenbergId: 84,
      genre: "Gothic",
    ),
    Book(
      id: "pg174",
      title: "The Picture of Dorian Gray",
      author: "Oscar Wilde",
      pages: 377,
      year: 1890,
      gutenbergId: 174,
      genre: "Fiction",
    ),
    Book(
      id: "pg1260",
      title: "Jane Eyre",
      author: "Charlotte Bronte",
      pages: 883,
      year: 1847,
      gutenbergId: 1260,
      genre: "Romance",
    ),
    Book(
      id: "pg98",
      title: "A Tale of Two Cities",
      author: "Charles Dickens",
      pages: 648,
      year: 1859,
      gutenbergId: 98,
      genre: "Historical",
    ),
  ];
}
