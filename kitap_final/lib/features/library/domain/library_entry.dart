import '../../catalogue/domain/book.dart';

class LibraryEntry {
  const LibraryEntry({required this.book, this.pagesRead = 0});

  final Book book;
  final int pagesRead;

  double get progress {
    if (book.pages <= 0) return 0;

    return (pagesRead / book.pages).clamp(0.0, 1.0).toDouble();
  }

  bool get isFinished {
    return book.pages > 0 && pagesRead >= book.pages;
  }

  LibraryEntry copyWith({int? pagesRead}) {
    return LibraryEntry(book: book, pagesRead: pagesRead ?? this.pagesRead);
  }
}
