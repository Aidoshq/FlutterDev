import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../domain/reader_document.dart';
import '../domain/reader_journal.dart';
import '../domain/reader_highlight.dart';
import '../domain/reader_repository.dart';

enum ReaderState { loading, empty, error, content }

enum ReaderTheme { paper, sepia, night }

class ReaderModel extends ChangeNotifier {
  ReaderModel(this.repository, {ReaderJournal? journal})
    : journal = journal ?? _asJournal(repository);
  static ReaderJournal? _asJournal(Object source) =>
      source is ReaderJournal ? source : null;
  final ReaderRepository repository;
  final ReaderJournal? journal;
  ReaderState state = ReaderState.loading;
  ReaderTheme theme = ReaderTheme.paper;
  double fontSize = 18;
  int index = 0;
  bool saving = false;
  bool bookmarkError = false;
  bool _disposed = false;
  List<String> _pages = [];
  List<ReaderChapter> _chapters = [];
  List<ReaderMark> _marks = [];
  List<ReaderHighlight> _highlights = [];
  ReaderHighlightStore? get _highlightStore {
    final Object source = repository;
    return source is ReaderHighlightStore ? source : null;
  }

  List<ReaderHighlight> get highlights => List.unmodifiable(_highlights);
  List<ReaderHighlight> get pageHighlights =>
      _highlights.where((item) => item.page == index).toList();
  String highlightText(ReaderHighlight item) =>
      _pages[item.page].substring(item.start, item.end);

  int get total => _pages.length;
  String get text => total == 0 ? '' : _pages[index];
  double get progress => total == 0 ? 0 : (index + 1) / total;
  List<ReaderChapter> get chapters => List.unmodifiable(_chapters);
  List<ReaderMark> get marks => List.unmodifiable(_marks);
  ReaderChapter? get chapter {
    for (final item in _chapters.reversed) {
      if (item.page <= index) return item;
    }
    return null;
  }

  ReaderMark? markAt(int page) {
    for (final mark in _marks) {
      if (mark.page == page) return mark;
    }
    return null;
  }

  bool get isBookmarked => markAt(index)?.bookmarked ?? false;
  String get note => markAt(index)?.note ?? '';

  static List<String> paginate(String raw, {int wordsPerPage = 210}) =>
      ReaderDocument.paginate(raw, wordsPerPage: wordsPerPage);

  Future<void> load() async {
    if (_disposed || saving) return;
    state = ReaderState.loading;
    bookmarkError = false;
    _notify();
    try {
      final document = ReaderDocument.parse(await repository.loadText());
      var saved = 0;
      var marks = <ReaderMark>[];
      var highlights = <ReaderHighlight>[];
      try {
        saved = await repository.loadBookmark();
        marks = await journal?.loadMarks() ?? [];
      } catch (error, stack) {
        developer.log(
          'Reading position unavailable',
          error: error,
          stackTrace: stack,
        );
        bookmarkError = true;
      }
      try {
        highlights = await _highlightStore?.loadHighlights() ?? [];
      } catch (error, stack) {
        developer.log(
          'Highlights unavailable',
          error: error,
          stackTrace: stack,
        );
        bookmarkError = true;
      }
      if (_disposed) return;
      _pages = document.pages;
      _chapters = document.chapters;
      _marks = marks.where((mark) => mark.page < total).toList();
      _highlights =
          highlights
              .where(
                (item) =>
                    item.page >= 0 &&
                    item.page < total &&
                    item.start >= 0 &&
                    item.end > item.start &&
                    item.end <= _pages[item.page].length,
              )
              .toList()
            ..sort(
              (a, b) => a.page != b.page
                  ? a.page.compareTo(b.page)
                  : a.start.compareTo(b.start),
            );
      index = total == 0 ? 0 : saved.clamp(0, total - 1).toInt();
      state = total == 0 ? ReaderState.empty : ReaderState.content;
      if (total > 0 && journal != null) {
        try {
          final savedProgress = await journal?.loadProgress() ?? 0;
          if (savedProgress <= 0) await journal?.saveProgress(progress);
        } catch (error, stack) {
          developer.log(
            'Could not save initial progress',
            error: error,
            stackTrace: stack,
          );
          bookmarkError = true;
        }
      }
    } catch (error, stack) {
      developer.log('Book unavailable', error: error, stackTrace: stack);
      if (_disposed) return;
      state = ReaderState.error;
    }
    _notify();
  }

  Future<void> goTo(int page) async {
    if (_disposed || saving || page < 0 || page >= total || page == index) {
      return;
    }
    index = page;
    await _save(() async {
      await repository.saveBookmark(page);
      await journal?.saveProgress(progress);
    });
  }

  Future<void> toggleBookmark() => _changeMark(index, !isBookmarked, note);
  Future<void> setNote(String value) =>
      _changeMark(index, isBookmarked, value.trim());
  Future<void> removeMark(int page) => _changeMark(page, false, '');

  Future<void> _changeMark(int page, bool bookmarked, String note) async {
    if (_disposed || saving || page < 0 || page >= total) return;
    final updated = _marks.where((mark) => mark.page != page).toList();
    if (bookmarked || note.isNotEmpty) {
      updated.add(ReaderMark(page: page, bookmarked: bookmarked, note: note));
    }
    updated.sort((a, b) => a.page.compareTo(b.page));
    await _save(() async {
      await journal?.saveMarks(updated);
      _marks = updated;
    });
  }

  Future<void> addHighlight(
    int start,
    int end, {
    int color = ReaderHighlight.defaultColor,
  }) async {
    if (_disposed ||
        saving ||
        total == 0 ||
        start < 0 ||
        end <= start ||
        end > text.length) {
      return;
    }
    if (text.substring(start, end).trim().isEmpty) return;
    final chosen = ReaderHighlight.normalizeColor(color);
    final samePage = <ReaderHighlight>[];
    for (final item in pageHighlights) {
      if (item.end <= start || item.start >= end) {
        samePage.add(item);
      } else {
        if (item.start < start) {
          samePage.add(
            ReaderHighlight(index, item.start, start, color: item.color),
          );
        }
        if (item.end > end) {
          samePage.add(
            ReaderHighlight(index, end, item.end, color: item.color),
          );
        }
      }
    }
    samePage.add(ReaderHighlight(index, start, end, color: chosen));
    samePage.sort((a, b) => a.start.compareTo(b.start));
    final merged = <ReaderHighlight>[];
    for (final item in samePage) {
      if (merged.isNotEmpty &&
          item.start <= merged.last.end &&
          item.color == merged.last.color) {
        final last = merged.removeLast();
        merged.add(
          ReaderHighlight(
            index,
            last.start,
            item.end > last.end ? item.end : last.end,
            color: item.color,
          ),
        );
      } else {
        merged.add(item);
      }
    }
    await _storeHighlights([
      ..._highlights.where((item) => item.page != index),
      ...merged,
    ]);
  }

  Future<void> removeHighlight(ReaderHighlight item) => _storeHighlights(
    _highlights
        .where(
          (other) =>
              other.page != item.page ||
              other.start != item.start ||
              other.end != item.end,
        )
        .toList(),
  );

  Future<void> _storeHighlights(List<ReaderHighlight> items) async {
    if (_disposed || saving) return;
    items.sort(
      (a, b) => a.page != b.page
          ? a.page.compareTo(b.page)
          : a.start.compareTo(b.start),
    );
    await _save(() async {
      await _highlightStore?.saveHighlights(items);
      _highlights = items;
    });
  }

  Future<void> _save(Future<void> Function() action) async {
    saving = true;
    bookmarkError = false;
    _notify();
    try {
      await action();
    } catch (error, stack) {
      developer.log(
        'Could not save reading data',
        error: error,
        stackTrace: stack,
      );
      bookmarkError = true;
    } finally {
      saving = false;
      _notify();
    }
  }

  void changeFont(double delta) {
    fontSize = (fontSize + delta).clamp(14.0, 28.0).toDouble();
    _notify();
  }

  void nextTheme() {
    theme = ReaderTheme.values[(theme.index + 1) % ReaderTheme.values.length];
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
