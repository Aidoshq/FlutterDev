import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/book.dart';
import 'book_cover.dart';
import 'book_detail_screen.dart';
import 'catalogue_model.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  String _selected = 'All';

  String _genre(Book book) {
    final value = book.genre.trim();
    return value.isEmpty ? 'Other books' : value;
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CatalogueModel>();
    final books = model.books;
    final genres = books.map(_genre).toSet().toList()..sort();
    final options = ['All', ...genres.where((genre) => genre != 'All')];
    final selected = options.contains(_selected) ? _selected : 'All';
    final visible = selected == 'All'
        ? books
        : books.where((book) => _genre(book) == selected).toList();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Row(
              children: [
                _GenreRail(
                  options: options,
                  selected: selected,
                  onSelected: (genre) => setState(() => _selected = genre),
                ),
                Expanded(child: _content(model, selected, visible)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(CatalogueModel model, String selected, List<Book> books) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Categories',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '$selected · ${books.length} books',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Expanded(child: _body(model, books)),
        ],
      ),
    );
  }

  Widget _body(CatalogueModel model, List<Book> books) {
    return switch (model.state) {
      CatalogueState.loading => const Center(
        child: CircularProgressIndicator(),
      ),
      CatalogueState.error => Center(
        child: FilledButton(
          onPressed: model.loadBooks,
          child: const Text('Retry'),
        ),
      ),
      CatalogueState.empty => const Center(child: Text('No books available')),
      CatalogueState.content =>
        books.isEmpty
            ? Center(
                child: TextButton(
                  onPressed: () => setState(() => _selected = 'All'),
                  child: const Text('Show all books'),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: books.length,
                separatorBuilder: (_, _) => const SizedBox(height: 17),
                itemBuilder: (context, index) => _GenreBookCard(
                  book: books[index],
                  genre: _genre(books[index]),
                  index: index,
                ),
              ),
    };
  }
}

class _GenreRail extends StatelessWidget {
  const _GenreRail({
    required this.options,
    required this.selected,
    required this.onSelected,
  });
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final width = 76.0 + ((scale - 1) * 12).clamp(0.0, 20.0).toDouble();
    return SizedBox(
      width: width,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _RailPainter())),
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Column(
              children: [
                const SizedBox(height: 12),
                IconButton(
                  tooltip: 'Back to catalogue',
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: IconButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 30),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: options.length,
                    itemBuilder: (context, index) => _item(options[index]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(String genre) {
    final active = selected == genre;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelected(genre),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 92),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 5),
              child: Center(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    genre,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: active ? AppTheme.green : Colors.white70,
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  const _RailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.width - 9;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(edge, 0);
    final waves = (size.height / 105).ceil().clamp(1, 100).toInt();
    final step = size.height / waves;
    for (var i = 0; i < waves; i++) {
      final y = i * step;
      path.cubicTo(
        edge - 27,
        y + step * .22,
        edge - 27,
        y + step * .28,
        edge,
        y + step * .5,
      );
      path.cubicTo(
        edge + 15,
        y + step * .72,
        edge + 15,
        y + step * .78,
        edge,
        y + step,
      );
    }
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, Paint()..color = AppTheme.black);
  }

  @override
  bool shouldRepaint(covariant _RailPainter oldDelegate) => false;
}

class _GenreBookCard extends StatelessWidget {
  const _GenreBookCard({
    required this.book,
    required this.genre,
    required this.index,
  });
  final Book book;
  final String genre;
  final int index;
  static const colors = [
    Color(0xFFE1E5BE),
    AppTheme.lavender,
    AppTheme.peach,
    AppTheme.mint,
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => BookDetailScreen(book: book)),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 19,
              bottom: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors[index % colors.length],
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 0, 9, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  BookCover(book: book, width: 72, height: 108),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 28, bottom: 5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            style: const TextStyle(
                              color: AppTheme.black,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            book.author,
                            style: const TextStyle(
                              color: AppTheme.black,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            genre,
                            style: const TextStyle(
                              color: Color(0xFF465A46),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
