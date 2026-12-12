import 'package:flutter_test/flutter_test.dart';
import 'package:kitap_final/features/catalogue/data/fake_book_repository.dart';
import 'package:kitap_final/features/catalogue/presentation/catalogue_model.dart';

void main() {
  test('Fake catalogue loads the next page and stops at the end', () async {
    final model = CatalogueModel(FakeBookRepository(paged: true));
    addTearDown(model.dispose);
    await model.loadBooks();
    expect(model.books.length, 3);
    expect(model.hasMore, isTrue);
    await model.loadMore();
    expect(model.books.length, 6);
    expect(model.books.map((book) => book.id).toSet().length, 6);
    expect(model.hasMore, isFalse);
    await model.loadMore();
    expect(model.books.length, 6);
  });

  test('Refreshing resets pagination', () async {
    final model = CatalogueModel(FakeBookRepository(paged: true));
    addTearDown(model.dispose);
    await model.loadBooks();
    await model.loadMore();
    await model.loadBooks();
    expect(model.books.length, 3);
    expect(model.hasMore, isTrue);
  });
}
