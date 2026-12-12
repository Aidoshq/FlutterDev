import 'package:flutter/material.dart';

import '../../../core/widgets/kitap_page_bar.dart';

import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../catalogue/presentation/book_cover.dart';
import '../../catalogue/presentation/book_detail_screen.dart';
import '../domain/library_entry.dart';
import 'library_model.dart';
import 'library_screen.dart';

enum _ShelfFilter { all, toRead, reading, finished }

class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen> {
  _ShelfFilter _filter = _ShelfFilter.all;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LibraryModel>();
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header(context, model)),
              if (model.state == LibraryState.content)
                SliverToBoxAdapter(child: _filters(model)),
              ...switch (model.state) {
                LibraryState.loading => [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                LibraryState.empty => [
                  SliverFillRemaining(hasScrollBody: false, child: _empty()),
                ],
                LibraryState.error => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(model.errorMessage ?? 'Could not load library'),
                          FilledButton(
                            onPressed: model.busy ? null : model.load,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                LibraryState.content => _shelves(_filtered(model.entries)),
              },
            ],
          ),
        ),
      ),
    );
  }

  List<LibraryEntry> _filtered(List<LibraryEntry> entries) => entries
      .where(
        (entry) => switch (_filter) {
          _ShelfFilter.all => true,
          _ShelfFilter.toRead => !entry.isFinished && entry.pagesRead == 0,
          _ShelfFilter.reading => !entry.isFinished && entry.pagesRead > 0,
          _ShelfFilter.finished => entry.isFinished,
        },
      )
      .toList();

  Widget _filters(LibraryModel model) {
    final counts = [
      model.totalBooks,
      model.totalBooks - model.readingBooks - model.finishedBooks,
      model.readingBooks,
      model.finishedBooks,
    ];
    const labels = ['All', 'To read', 'Reading', 'Finished'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Row(
        children: [
          for (final filter in _ShelfFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${labels[filter.index]} ${counts[filter.index]}'),
                selected: filter == _filter,
                onSelected: (_) => setState(() => _filter = filter),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, LibraryModel model) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Edit collection',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: kitapPageBar(context, 'Edit collection'),
                      body: const LibraryScreen(),
                    ),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded),
              ),
            ],
          ),
          const Text(
            'My favourite',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const Text(
            'BOOKS',
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 42,
              letterSpacing: 1,
            ),
          ),
          Text(
            '${model.totalBooks} saved · ${model.finishedBooks} finished',
            textAlign: TextAlign.center,
          ),
          if (model.errorMessage != null)
            Text(model.errorMessage ?? '', textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _empty() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_library_outlined, size: 68),
          const SizedBox(height: 16),
          const Text(
            'Your shelves are waiting',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Add a few books to start your collection.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: widget.onBrowse,
            child: const Text('Add books'),
          ),
        ],
      ),
    ),
  );

  List<Widget> _shelves(List<LibraryEntry> entries) {
    if (entries.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No books in this section yet.'),
                TextButton(
                  onPressed: () => setState(() => _filter = _ShelfFilter.all),
                  child: const Text('Show all books'),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    final groups = <String, List<LibraryEntry>>{};
    for (final entry in entries) {
      (groups[entry.book.genre] ??= []).add(entry);
    }
    const colors = [
      AppTheme.peach,
      AppTheme.mint,
      AppTheme.lavender,
      AppTheme.green,
    ];
    return [
      for (final (index, group) in groups.entries.indexed)
        SliverToBoxAdapter(
          child: _Shelf(
            title: group.key,
            books: group.value,
            color: colors[index % colors.length],
          ),
        ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: FilledButton.icon(
              onPressed: widget.onBrowse,
              icon: const Icon(Icons.add),
              label: const Text('Add books'),
            ),
          ),
        ),
      ),
    ];
  }
}

class _Shelf extends StatelessWidget {
  const _Shelf({required this.title, required this.books, required this.color});
  final String title;
  final List<LibraryEntry> books;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text('${books.length} ${books.length == 1 ? 'book' : 'books'}'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Stack(
            children: [
              Positioned(
                left: 10,
                right: 10,
                bottom: 0,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [for (final entry in books) _tile(context, entry)],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, LibraryEntry entry) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Semantics(
        button: true,
        label:
            '${entry.book.title}, ${(entry.progress * 100).floor()} percent read',
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BookDetailScreen(book: entry.book),
            ),
          ),
          child: CustomPaint(
            foregroundPainter: _CoverProgressPainter(entry.progress),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: BookCover(book: entry.book, width: 92, height: 136),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverProgressPainter extends CustomPainter {
  const _CoverProgressPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.6);
    if (rect.isEmpty) return;
    final x = rect.center.dx;
    const radius = 8.0;
    final path = Path()
      ..moveTo(x, rect.top)
      ..lineTo(rect.right - radius, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + radius)
      ..lineTo(rect.right, rect.bottom - radius)
      ..quadraticBezierTo(
        rect.right,
        rect.bottom,
        rect.right - radius,
        rect.bottom,
      )
      ..lineTo(rect.left + radius, rect.bottom)
      ..quadraticBezierTo(
        rect.left,
        rect.bottom,
        rect.left,
        rect.bottom - radius,
      )
      ..lineTo(rect.left, rect.top + radius)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + radius, rect.top)
      ..close();
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFCDD6CA);
    canvas.drawPath(path, paint);
    final fraction = progress.clamp(0.0, 1.0).toDouble();
    if (fraction == 0) return;
    paint.color = const Color(0xFF64865B);
    if (fraction == 1) {
      canvas.drawPath(path, paint);
    } else {
      final metric = path.computeMetrics().first;
      canvas.drawPath(metric.extractPath(0, metric.length * fraction), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoverProgressPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
