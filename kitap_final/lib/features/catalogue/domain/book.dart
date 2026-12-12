class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.pages,
    this.coverId,
    this.year,
    this.isbn,
    this.gutenbergId,
    this.genre = 'Other books',
  });
  final String id;
  final String title;
  final String author;
  final int pages;
  final int? coverId;
  final int? year;
  final String? isbn;
  final int? gutenbergId;
  final String genre;
  String? get coverUrl {
    final id = coverId;
    final code = isbn;
    if (id != null) {
      return 'https://covers.openlibrary.org/b/id/$id-L.jpg?default=false';
    }
    if (code != null) {
      return 'https://covers.openlibrary.org/b/isbn/$code-L.jpg?default=false';
    }
    final ebook = gutenbergId;
    if (ebook != null) {
      return 'https://www.gutenberg.org/cache/epub/$ebook/pg$ebook.cover.medium.jpg';
    }
    return null;
  }
}
