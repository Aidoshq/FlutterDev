import 'package:flutter_test/flutter_test.dart';
import 'package:kitap_final/features/reader/domain/reader_highlight.dart';
import 'package:kitap_final/features/reader/domain/reader_repository.dart';
import 'package:kitap_final/features/reader/presentation/reader_model.dart';

class _MemoryReader implements ReaderRepository, ReaderHighlightStore {
  int position = 0;
  List<ReaderHighlight> items = [];
  @override
  Future<String> loadText() async => 'CHAPTER I.\n\nOne two three four.';
  @override
  Future<int> loadBookmark() async => position;
  @override
  Future<void> saveBookmark(int page) async {
    position = page;
  }

  @override
  Future<List<ReaderHighlight>> loadHighlights() async => List.of(items);
  @override
  Future<void> saveHighlights(List<ReaderHighlight> highlights) async {
    items = List.of(highlights);
  }
}

void main() {
  test('Highlight offsets are saved and restored', () async {
    final repository = _MemoryReader();
    final first = ReaderModel(repository);
    await first.load();
    await first.addHighlight(0, 3);
    expect(first.highlightText(first.highlights.single), 'One');
    first.dispose();
    final reopened = ReaderModel(repository);
    addTearDown(reopened.dispose);
    await reopened.load();
    expect(reopened.highlightText(reopened.highlights.single), 'One');
    await reopened.removeHighlight(reopened.highlights.single);
    expect(repository.items, isEmpty);
  });
  test('Overlapping ranges merge and invalid ranges are ignored', () async {
    final repository = _MemoryReader();
    final model = ReaderModel(repository);
    addTearDown(model.dispose);
    await model.load();
    await model.addHighlight(0, 3);
    await model.addHighlight(2, 7);
    await model.addHighlight(-1, 7);
    await model.addHighlight(1, 500);
    expect(model.highlights.length, 1);
    expect(model.highlightText(model.highlights.single), 'One two');
  });
  test('Older highlights without a color stay yellow', () {
    final item = ReaderHighlight.fromJson({'page': 0, 'start': 0, 'end': 3});
    expect(item?.color, ReaderHighlight.defaultColor);
  });
  test('A second color preserves the surrounding highlighted text', () async {
    final repo = _MemoryReader();
    final model = ReaderModel(repo);
    addTearDown(model.dispose);
    await model.load();
    await model.addHighlight(0, 7);
    await model.addHighlight(4, 7, color: 0xFFC4DDB0);
    expect(model.highlights.map((item) => item.color), [
      ReaderHighlight.defaultColor,
      0xFFC4DDB0,
    ]);
    expect(model.highlights.map(model.highlightText), ['One ', 'two']);
    final restored = ReaderHighlight.fromJson(repo.items.last.toJson());
    expect(restored?.color, 0xFFC4DDB0);
  });
}
