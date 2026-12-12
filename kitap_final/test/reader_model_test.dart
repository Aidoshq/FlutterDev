import 'package:flutter_test/flutter_test.dart';

import 'package:kitap_final/features/reader/domain/reader_repository.dart';
import 'package:kitap_final/features/reader/presentation/reader_model.dart';

class MemoryReaderRepository implements ReaderRepository {
  MemoryReaderRepository(this.text, {this.bookmark = 0});
  final String text;
  int bookmark;
  @override
  Future<String> loadText() async => text;
  @override
  Future<int> loadBookmark() async => bookmark;
  @override
  Future<void> saveBookmark(int page) async {
    bookmark = page;
  }
}

void main() {
  test('Pagination preserves every word', () {
    final pages = ReaderModel.paginate(
      'one two three four five',
      wordsPerPage: 2,
    );
    expect(pages, ['one two', 'three four', 'five']);
  });
  test('Reader restores and updates bookmark', () async {
    final repository = MemoryReaderRepository(
      List.filled(500, 'word').join(' '),
      bookmark: 1,
    );
    final model = ReaderModel(repository);
    addTearDown(model.dispose);
    await model.load();
    expect(model.state, ReaderState.content);
    expect(model.index, 1);
    await model.goTo(2);
    expect(repository.bookmark, 2);
    expect(model.progress, 1);
  });
  test('Empty book has empty state', () async {
    final model = ReaderModel(MemoryReaderRepository('  '));
    addTearDown(model.dispose);
    await model.load();
    expect(model.state, ReaderState.empty);
  });
}
