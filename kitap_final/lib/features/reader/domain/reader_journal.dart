class ReaderMark {
  const ReaderMark({
    required this.page,
    this.bookmarked = false,
    this.note = '',
  });
  final int page;
  final bool bookmarked;
  final String note;

  Map<String, Object> toJson() => {
    'page': page,
    'bookmarked': bookmarked,
    'note': note,
  };
  static ReaderMark? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final page = value['page'];
    if (page is! int || page < 0) return null;
    return ReaderMark(
      page: page,
      bookmarked: value['bookmarked'] == true,
      note: value['note'] is String ? value['note'] as String : '',
    );
  }
}

abstract interface class ReaderJournal {
  Future<List<ReaderMark>> loadMarks();
  Future<void> saveMarks(List<ReaderMark> marks);
  Future<double> loadProgress();
  Future<void> saveProgress(double progress);
}
