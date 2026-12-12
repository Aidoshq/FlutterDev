import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kitap_final/core/api/api_client.dart';
import 'package:kitap_final/features/catalogue/data/fake_book_repository.dart';
import 'package:kitap_final/features/catalogue/domain/book.dart';
import 'package:kitap_final/features/catalogue/domain/book_repository.dart';
import 'package:kitap_final/features/catalogue/presentation/catalogue_model.dart';

class _CachedCatalogue extends FakeBookRepository
    implements CatalogueFailureSource {
  bool unavailable = true;

  @override
  bool get isStale => unavailable;

  @override
  String? get refreshError => unavailable ? ServerException(503).message : null;
}

class _PageFailure extends FakeBookRepository {
  _PageFailure() : super(paged: true);
  bool unavailable = true;

  @override
  Future<List<Book>> getNextPage() async {
    if (unavailable) throw ServerException(503);
    return super.getNextPage();
  }
}

void main() {
  test('HTTP 503 maps to a server error, not offline', () {
    expect(
      () => ApiClient.decodeResponse(http.Response('Unavailable', 503)),
      throwsA(isA<ServerException>().having((e) => e.status, 'status', 503)),
    );
  });

  test('HTTP 401 and 404 have distinct exceptions', () {
    expect(
      () => ApiClient.decodeResponse(http.Response('', 401)),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(
      () => ApiClient.decodeResponse(http.Response('', 404)),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('Malformed JSON is a bad response, not offline', () {
    expect(
      () => ApiClient.decodeResponse(http.Response('not JSON', 200)),
      throwsA(isA<BadResponseException>()),
    );
  });

  test('Cached catalogue stays readable and retry clears the error', () async {
    final source = _CachedCatalogue();
    final model = CatalogueModel(source);
    addTearDown(model.dispose);
    await model.loadBooks();
    expect(model.state, CatalogueState.content);
    expect(model.books, isNotEmpty);
    expect(model.isStale, isTrue);
    expect(model.refreshError, contains('503'));
    source.unavailable = false;
    await model.loadBooks();
    expect(model.isStale, isFalse);
    expect(model.refreshError, isNull);
  });

  test('A failed next page keeps books and retry appends them', () async {
    final source = _PageFailure();
    final model = CatalogueModel(source);
    addTearDown(model.dispose);
    await model.loadBooks();
    await model.loadMore();
    expect(model.books.length, 3);
    expect(model.pageError, contains('503'));
    expect(model.hasMore, isTrue);
    source.unavailable = false;
    await model.loadMore();
    expect(model.books.length, 6);
    expect(model.pageError, isNull);
  });
}
