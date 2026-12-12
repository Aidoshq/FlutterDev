import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../../features/catalogue/domain/book.dart';
import '../../features/catalogue/presentation/book_cover.dart';
import '../../features/catalogue/presentation/catalogue_model.dart';
import '../../features/catalogue/presentation/catalogue_screen.dart';
import '../../features/catalogue/presentation/categories_screen.dart';
import '../../features/catalogue/presentation/book_detail_screen.dart';
import '../../features/library/presentation/bookshelf_screen.dart';
import '../../features/swap/presentation/home_swap.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _select(int index) {
    setState(() => _index = index);
  }

  void _openGenres() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CategoriesScreen()));
  }

  Widget _genresItem() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _openGenres,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.grid_view_rounded, color: Colors.white70, size: 24),
              SizedBox(height: 5),
              Text(
                'Genres',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _searchBooks() async {
    final books = context.read<CatalogueModel>().books;

    final book = await showSearch<Book?>(
      context: context,
      delegate: _BookSearch(books),
    );

    if (!mounted || book == null) return;

    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const CatalogueScreen(),
          BookshelfScreen(onBrowse: () => _select(0)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: _navigation(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navigation() {
    final extraHeight = MediaQuery.textScalerOf(context).scale(12) - 12;

    return SizedBox(
      height: 92 + extraHeight.clamp(0.0, 40.0),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(child: CustomPaint(painter: _WavePainter())),
          Positioned.fill(
            top: 25,
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _navItem(0, Icons.home_outlined, 'Home')),
                      Expanded(child: _genresItem()),
                    ],
                  ),
                ),

                const SizedBox(width: 85),

                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _navItem(
                          1,
                          Icons.auto_stories_outlined,
                          'Library',
                        ),
                      ),
                      const Expanded(child: SwapChatsNavItem()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(top: 0, child: _centerButton()),
        ],
      ),
    );
  }

  Widget _centerButton() {
    return Container(
      width: 60,
      height: 60,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFC8DDBB), Color(0xFF83A879)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: IconButton(
        tooltip: 'Find a book',
        onPressed: _searchBooks,
        icon: const Icon(Icons.search_rounded, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final selected = _index == index;
    final color = selected ? AppTheme.green : Colors.white54;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _select(index),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 25),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = w / 2;

    final path = Path()
      ..moveTo(0, 25)
      ..quadraticBezierTo(c - 75, 5, c - 46, 18)
      ..cubicTo(c - 32, 23, c - 38, 65, c, 65)
      ..cubicTo(c + 38, 65, c + 32, 23, c + 46, 18)
      ..quadraticBezierTo(c + 75, 5, w, 25)
      ..lineTo(w, h - 24)
      ..quadraticBezierTo(w, h, w - 24, h)
      ..lineTo(24, h)
      ..quadraticBezierTo(0, h, 0, h - 24)
      ..close();

    canvas.drawPath(path, Paint()..color = AppTheme.black);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return false;
  }
}

class _BookSearch extends SearchDelegate<Book?> {
  _BookSearch(this.books)
    : super(
        searchFieldLabel: 'Find a book...',
        searchFieldStyle: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w500,
        ),
      );

  final List<Book> books;

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);

    return theme.copyWith(
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
      ),
    );
  }

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    tooltip: 'Back',
    onPressed: () => close(context, null),
    style: IconButton.styleFrom(backgroundColor: Colors.transparent),
    icon: const Icon(Icons.chevron_left_rounded, size: 28),
  );

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(
        tooltip: 'Clear search',
        onPressed: () => query = '',
        style: IconButton.styleFrom(backgroundColor: Colors.transparent),
        icon: const Icon(Icons.close_rounded, size: 22),
      ),
    const SizedBox(width: 8),
  ];

  @override
  Widget buildResults(BuildContext context) => _results(context);

  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    final text = query.trim().toLowerCase();

    final filtered = books
        .where(
          (book) =>
              book.title.toLowerCase().contains(text) ||
              book.author.toLowerCase().contains(text),
        )
        .toList();

    final color = Theme.of(context).colorScheme.onSurface;

    if (filtered.isEmpty) {
      return const Center(child: Text('No books found'));
    }

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      itemCount: filtered.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            text.isEmpty
                ? 'Explore books'
                : 'Search results · ${filtered.length}',
            style: TextStyle(
              color: color.withValues(alpha: .65),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          );
        }

        final book = filtered[index - 1];

        return Material(
          color: color.withValues(alpha: .045),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => close(context, book),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  BookCover(book: book, width: 42, height: 62),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          style: TextStyle(
                            color: color,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          book.author,
                          style: TextStyle(
                            color: color.withValues(alpha: .65),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: color.withValues(alpha: .5),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
