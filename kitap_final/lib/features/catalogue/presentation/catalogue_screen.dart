import 'package:flutter/material.dart';

import '../../account/presentation/profile_screen.dart';

import '../../swap/presentation/home_swap.dart';

import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/book.dart';
import 'book_cover.dart';
import 'book_detail_screen.dart';
import 'catalogue_model.dart';

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  String _query = '';

  void _openBook(Book book) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => BookDetailScreen(book: book)));
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CatalogueModel>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _header(),
                  const SizedBox(height: 20),
                  _search(),
                  const SizedBox(height: 20),
                  Expanded(child: _body(model)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return const Padding(
      padding: EdgeInsets.only(top: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'kitap.',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -2,
                  ),
                ),
                Text('A little more reading.'),
              ],
            ),
          ),
          HomeNotificationsButton(),
          SizedBox(width: 8),
          HomeProfileButton(),
        ],
      ),
    );
  }

  Widget _search() {
    return TextField(
      onChanged: (value) {
        setState(() {
          _query = value.trim().toLowerCase();
        });
      },
      decoration: InputDecoration(
        hintText: 'Find your next read...',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _body(CatalogueModel model) {
    return switch (model.state) {
      CatalogueState.loading => const Center(
        child: CircularProgressIndicator(),
      ),
      CatalogueState.empty => const Center(child: Text('No books available')),
      CatalogueState.error => Center(
        child: FilledButton.icon(
          onPressed: model.loadBooks,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ),
      CatalogueState.content => _content(model.books),
    };
  }

  Widget _content(List<Book> books) {
    final filtered = books.where((book) {
      return book.title.toLowerCase().contains(_query) ||
          book.author.toLowerCase().contains(_query);
    }).toList();

    return ListView(
      children: [
        const HomeSwapBanner(),
        const SizedBox(height: 24),
        if (_query.isEmpty) ...[
          _sectionTitle('Popular books'),
          const SizedBox(height: 16),
          _popular(books),
          const SizedBox(height: 30),
        ],
        _sectionTitle(_query.isEmpty ? 'All books' : 'Search results'),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('No matching books'),
            ),
          )
        else
          _bookGrid(filtered),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.5,
      ),
    );
  }

  Widget _popular(List<Book> books) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: books.take(3).map((book) {
          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: SizedBox(width: 270, child: _bookCard(book, AppTheme.mint)),
          );
        }).toList(),
      ),
    );
  }

  Widget _bookGrid(List<Book> books) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;

        final width = wide
            ? (constraints.maxWidth - 16) / 2
            : constraints.maxWidth;

        const colors = [
          AppTheme.mint,
          AppTheme.lavender,
          AppTheme.peach,
          Color(0xFFE1E5BE),
        ];

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: List.generate(
            books.length,
            (index) => SizedBox(
              width: width,
              child: _bookCard(books[index], colors[index % colors.length]),
            ),
          ),
        );
      },
    );
  }

  Widget _bookCard(Book book, Color color) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _openBook(book),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              BookCover(book: book, width: 85, height: 125),
              const SizedBox(width: 14),
              Expanded(child: _bookInfo(book)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bookInfo(Book book) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          book.title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppTheme.black,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          book.author,
          style: const TextStyle(color: AppTheme.black, fontSize: 13),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Icon(
              Icons.auto_stories_outlined,
              size: 16,
              color: AppTheme.black,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${book.pages} pages',
                style: const TextStyle(color: AppTheme.black, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
