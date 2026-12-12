class ReaderHighlight {
  const ReaderHighlight(
    this.page,
    this.start,
    this.end, {
    this.color = defaultColor,
  });
  static const int defaultColor = 0xFFFFE38A;
  static const List<int> colors = [
    defaultColor,
    0xFFC4DDB0,
    0xFFF4B8CE,
    0xFFB9D8F1,
  ];
  final int page;
  final int start;
  final int end;
  final int color;

  static int normalizeColor(Object? value) =>
      value is int && colors.contains(value) ? value : defaultColor;

  Map<String, int> toJson() => {
    'page': page,
    'start': start,
    'end': end,
    'color': color,
  };

  static ReaderHighlight? fromJson(Object? value) {
    if (value is! Map) return null;
    final page = value['page'];
    final start = value['start'];
    final end = value['end'];
    if (page is! int ||
        start is! int ||
        end is! int ||
        page < 0 ||
        start < 0 ||
        end <= start) {
      return null;
    }
    return ReaderHighlight(
      page,
      start,
      end,
      color: normalizeColor(value['color']),
    );
  }
}

abstract interface class ReaderHighlightStore {
  Future<List<ReaderHighlight>> loadHighlights();
  Future<void> saveHighlights(List<ReaderHighlight> highlights);
}
