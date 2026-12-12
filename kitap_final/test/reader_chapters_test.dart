import 'package:flutter_test/flutter_test.dart';

import 'package:kitap_final/features/reader/domain/reader_document.dart';
import 'package:kitap_final/features/reader/domain/reader_journal.dart';
import 'package:kitap_final/features/reader/domain/reader_repository.dart';
import 'package:kitap_final/features/reader/presentation/reader_model.dart';

class MemoryJournal implements ReaderRepository, ReaderJournal {
  int position = 0;
  double progress = 0;
  List<ReaderMark> marks = [];
  @override
  Future<String> loadText() async =>
      'CHAPTER I.\n\n${List.filled(250, 'first').join(' ')}\n\nCHAPTER II.\n\nSecond chapter.';
  @override
  Future<int> loadBookmark() async => position;
  @override
  Future<void> saveBookmark(int page) async {
    position = page;
  }

  @override
  Future<double> loadProgress() async => progress;
  @override
  Future<void> saveProgress(double value) async {
    progress = value;
  }

  @override
  Future<List<ReaderMark>> loadMarks() async => List.of(marks);
  @override
  Future<void> saveMarks(List<ReaderMark> value) async {
    marks = List.of(value);
  }
}

void main() {
  test('Chapters are navigable and illustration captions are hidden', () {
    final document = ReaderDocument.parse(
      'PRIDE. and PREJUDICE\n\nCHAPTER I.\n\n[Illustration: some picture]\n\nOne two three.\n\nCHAPTER II.\n\nFour five.',
    );
    expect(document.chapters.map((chapter) => chapter.title), [
      'CHAPTER I.',
      'CHAPTER II.',
    ]);
    expect(document.chapters.last.page, 1);
    expect(document.pages.first, 'One two three.');
  });
  test(
    'Illustrated chapter heading is retained and nested captions are removed',
    () {
      final document = ReaderDocument.parse(
        'PRIDE. and PREJUDICE\n[Illustration: PRIDE AND PREJUDICE\n\nChapter I.]\n\nFirst words.\n\n[Illustration: Caption\n[_Copyright 1894._]]\n\nMore words.\n\nCHAPTER II.\n\nSecond words.',
      );
      expect(document.chapters.map((chapter) => chapter.title), [
        'Chapter I.',
        'CHAPTER II.',
      ]);
      expect(document.pages.first, 'First words.\n\nMore words.');
    },
  );
  test('Contents duplicate is skipped', () {
    final document = ReaderDocument.parse(
      'CHAPTER I.\nCHAPTER II.\n\nCHAPTER I.\n\nFirst text.\n\nCHAPTER II.\n\nSecond text.',
    );
    expect(document.chapters.length, 2);
    expect(document.pages, ['First text.', 'Second text.']);
  });
  test('Bookmark and note survive reopening and remain independent', () async {
    final repo = MemoryJournal();
    final model = ReaderModel(repo);
    await model.load();
    await model.goTo(model.chapters.last.page);
    await model.toggleBookmark();
    await model.setNote('Remember this');
    expect(repo.progress, 1);
    model.dispose();
    final reopened = ReaderModel(repo);
    addTearDown(reopened.dispose);
    await reopened.load();
    expect(reopened.index, 2);
    expect(reopened.isBookmarked, true);
    expect(reopened.note, 'Remember this');
    await reopened.toggleBookmark();
    expect(reopened.note, 'Remember this');
    await reopened.setNote('');
    expect(reopened.marks, isEmpty);
  });
  test('Reader mark round trip', () {
    final mark = ReaderMark.fromJson(
      const ReaderMark(page: 3, bookmarked: true, note: 'hello').toJson(),
    );
    expect(mark?.page, 3);
    expect(mark?.note, 'hello');
    expect(mark?.bookmarked, true);
  });
}
