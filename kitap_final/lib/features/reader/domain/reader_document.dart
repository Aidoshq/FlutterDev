class ReaderChapter {
  const ReaderChapter(this.title, this.page);
  final String title;
  final int page;
}

class ReaderDocument {
  const ReaderDocument(this.pages, this.chapters);
  final List<String> pages;
  final List<ReaderChapter> chapters;

  static ReaderDocument parse(String raw, {int wordsPerPage = 210}) {
    var body = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final start = RegExp(
      r'^\*\*\*\s*START OF (?:THE|THIS) PROJECT GUTENBERG EBOOK[^\n]*\*\*\*',
      multiLine: true,
      caseSensitive: false,
    ).firstMatch(body);
    if (start != null) body = body.substring(start.end);
    final end = RegExp(
      r'^\*\*\*\s*END OF (?:THE|THIS) PROJECT GUTENBERG EBOOK[^\n]*\*\*\*',
      multiLine: true,
      caseSensitive: false,
    ).firstMatch(body);
    if (end != null) body = body.substring(0, end.start);
    // Chapter headings in illustrated Gutenberg editions can be inside the caption.
    final illustration = RegExp(
      r'\[(?:Illustration|Colophon|Copyright)\b(?:[^\[\]]|\[[^\[\]]*\])*\]',
      caseSensitive: false,
    );
    final captionChapter = RegExp(
      r'(?:^|[\n:])[ \t]*(CHAPTER[ \t]+(?:[IVXLCDM]+|\d+)\.?)[ \t]*(?=\n|\])',
      caseSensitive: false,
    );
    body = body.replaceAllMapped(illustration, (match) {
      final chapter = captionChapter.firstMatch(match.group(0) ?? '')?.group(1);
      return chapter == null ? '' : '\n\n$chapter\n\n';
    });
    body = body.replaceAll(
      RegExp(r'\{(?:\d+|[ivxlcdm]+)\}', caseSensitive: false),
      '',
    );
    body = body.replaceAllMapped(
      RegExp(r'\^\{([^}]+)\}'),
      (m) => m.group(1) ?? '',
    );
    // Gutenberg plain-text editions sometimes use underscores for emphasis.
    body = body.replaceAllMapped(
      RegExp(r'_([^_\n]+)_'),
      (match) => match.group(1) ?? '',
    );
    final heading = RegExp(
      r'^[ \t]*(?:CHAPTER[ \t]+(?:[IVXLCDM]+|\d+)(?:\.|:)?(?:[ \t]+[^\n]{1,85})?|LETTER[ \t]+(?:[IVXLCDM]+|\d+)\.?)[ \t]*$',
      multiLine: true,
      caseSensitive: false,
    );
    var matches = heading.allMatches(body).toList();
    // Prefer the later, substantive chapter I if the book repeats its contents list.
    final first = RegExp(r'^CHAPTER\s+(?:I|1)(?:\b|\.)', caseSensitive: false);
    final firsts = matches
        .where((m) => first.hasMatch(m.group(0)?.trim() ?? ''))
        .toList();
    if (firsts.length > 1) {
      final later = firsts[1];
      final precedingWords = body
          .substring(firsts.first.end, later.start)
          .split(RegExp(r'\s+'))
          .length;
      // A short repeated heading sequence is commonly a contents list.
      if (precedingWords < 1800) {
        matches = matches.where((m) => m.start >= later.start).toList();
      }
    }
    final pages = <String>[];
    final chapters = <ReaderChapter>[];
    void add(String title, String text) {
      final chunk = paginate(text, wordsPerPage: wordsPerPage);
      if (chunk.isEmpty) return;
      chapters.add(ReaderChapter(title, pages.length));
      pages.addAll(chunk);
    }

    if (matches.isEmpty) {
      add('Full text', body);
    } else {
      // Keep substantial opening material for epistolary works and prefaces.
      final opening = body.substring(0, matches.first.start).trim();
      final pride = RegExp(
        r'pride\s*\.?\s+and\s+prejudice',
        caseSensitive: false,
      ).hasMatch(opening);
      if (!pride && opening.split(RegExp(r'\s+')).length > 350) {
        add('Introduction', opening);
      }
      for (var i = 0; i < matches.length; i++) {
        final match = matches[i];
        final stop = i + 1 < matches.length
            ? matches[i + 1].start
            : body.length;
        final name = (match.group(0) ?? '').trim();
        add(name, body.substring(match.end, stop));
      }
    }
    return ReaderDocument(
      List.unmodifiable(pages),
      List.unmodifiable(chapters),
    );
  }

  static List<String> paginate(String raw, {int wordsPerPage = 210}) {
    if (wordsPerPage <= 0) throw ArgumentError.value(wordsPerPage);
    final pages = <String>[];
    final current = <String>[];
    for (final paragraph
        in raw.replaceAll('\r\n', '\n').split(RegExp(r'\n\s*\n'))) {
      final clean = paragraph.trim();
      if (clean.isEmpty) continue;
      final words = clean.split(RegExp(r'\s+'));
      for (var i = 0; i < words.length; i++) {
        current.add(
          i == 0 && current.isNotEmpty ? '\n\n${words[i]}' : words[i],
        );
        if (current.length == wordsPerPage) {
          pages.add(current.join(' ').replaceAll(' \n\n', '\n\n'));
          current.clear();
        }
      }
    }
    if (current.isNotEmpty) {
      pages.add(current.join(' ').replaceAll(' \n\n', '\n\n'));
    }
    return pages;
  }
}
