import 'package:flutter/material.dart';

import '../../../core/widgets/kitap_page_bar.dart';

import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../library/presentation/library_model.dart';
import '../../reader/domain/reader_repository.dart';
import '../../reader/domain/reader_journal.dart';
import '../../reader/presentation/reader_screen.dart';
import '../domain/book.dart';
import 'book_cover.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.book});
  final Book book;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  Book get book => widget.book;
  bool get _canRead => book.gutenbergId != null;
  Future<(int, double)>? _position;

  ReaderRepository? _repository(BuildContext context) {
    final id = book.gutenbergId;
    return id == null ? null : context.read<ReaderRepositoryFactory>()(id);
  }

  Future<(int, double)> _loadPosition() async {
    final repository = _repository(context);
    if (repository == null) return (0, 0.0);
    final page = await repository.loadBookmark();
    final Object source = repository;
    final progress = source is ReaderJournal
        ? await source.loadProgress()
        : 0.0;
    return (page, progress.clamp(0.0, 1.0).toDouble());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position ??= _loadPosition();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: kitapPageBar(context, 'kitap. / book'),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: constraints.maxWidth >= 600
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _hero()),
                            const SizedBox(width: 24),
                            Expanded(child: _info(context)),
                          ],
                        )
                      : Column(
                          children: [
                            _hero(),
                            const SizedBox(height: 20),
                            _info(context),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _hero() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppTheme.peach, AppTheme.cream],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Column(
      children: [
        BookCover(book: book, width: 150, height: 220),
        const SizedBox(height: 20),
        Text(
          book.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.black,
            fontFamily: 'serif',
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          book.author,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.black, fontSize: 15),
        ),
      ],
    ),
  );

  Widget _info(BuildContext context) {
    final library = context.watch<LibraryModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_canRead)
          FutureBuilder<(int, double)>(
            future: _position,
            builder: (context, snapshot) {
              final data = snapshot.data;
              final started = data != null && data.$2 > 0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                    onPressed:
                        library.busy ||
                            snapshot.connectionState != ConnectionState.done
                        ? null
                        : () => _openReader(context),
                    icon: const Icon(Icons.auto_stories_outlined),
                    label: Text(started ? 'Continue reading' : 'Read now'),
                  ),
                  const SizedBox(height: 14),
                  if (snapshot.hasError)
                    const Text('Saved reading position is unavailable.')
                  else if (data != null)
                    _progressCard(data, library)
                  else
                    const LinearProgressIndicator(),
                ],
              );
            },
          )
        else
          const Text('Full text is not available for this edition.'),
        const SizedBox(height: 12),
        _addButton(context, library),
        const SizedBox(height: 24),
        Text(
          'About the book',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Text(_summary, style: const TextStyle(height: 1.6, fontSize: 15)),
        const SizedBox(height: 20),
        if (book.year != null) Text('First published: ${book.year}'),
        if (_canRead)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Full English text · Project Gutenberg #${book.gutenbergId}',
            ),
          ),
      ],
    );
  }

  Widget _progressCard((int, double) data, LibraryModel library) {
    final (page, progress) = data;
    double? libraryProgress;
    for (final entry in library.entries) {
      if (entry.book.id == book.id) {
        libraryProgress = entry.progress;
        break;
      }
    }
    final manualDifference =
        libraryProgress != null &&
        (libraryProgress - progress).abs() >
            (book.pages > 0 ? 1 / book.pages : .01) + .000001;
    final status = progress >= 1
        ? 'Finished'
        : progress > 0
        ? 'Reading'
        : 'Not started';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your reading progress',
                  style: TextStyle(
                    color: AppTheme.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).floor()}%',
                style: const TextStyle(
                  color: AppTheme.black,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            color: const Color(0xFF526D4C),
            backgroundColor: Colors.white70,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 10),
          Text(
            progress > 0
                ? '$status · Last saved page ${page + 1}'
                : 'Not started · No saved page yet',
            style: const TextStyle(color: AppTheme.black),
          ),
          if (manualDifference)
            Text(
              'Library tracking: ${(libraryProgress * 100).floor()}% (manually updated)',
              style: const TextStyle(color: AppTheme.black, fontSize: 12),
            ),
        ],
      ),
    );
  }

  Widget _addButton(BuildContext context, LibraryModel library) {
    final added = library.contains(book.id);
    return OutlinedButton.icon(
      onPressed: added || library.busy
          ? null
          : () async {
              final success = await library.addBook(book);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success ? 'Added to your library!' : 'Could not add book',
                  ),
                ),
              );
            },
      icon: Icon(
        added ? Icons.check_circle_outline : Icons.bookmark_add_outlined,
      ),
      label: Text(added ? 'Already in your library' : 'Add to library'),
    );
  }

  Future<void> _openReader(BuildContext context) async {
    final repository = _repository(context);
    if (repository == null) return;
    final library = context.read<LibraryModel>();
    if (library.busy) return;
    if (!library.contains(book.id)) {
      final saved = await library.addBook(book);
      if (!context.mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save book. Try again.')),
        );
        return;
      }
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(
          repository: repository,
          title: book.title,
          author: book.author,
        ),
      ),
    );
    if (!context.mounted) return;
    await library.load();
    if (mounted) {
      setState(() {
        _position = _loadPosition();
      });
    }
  }

  String get _summary => switch (book.gutenbergId) {
    1342 => 'Elizabeth Bennet must navigate family expectations, social conventions and her own first impressions. When she meets the reserved Mr. Darcy, their misunderstandings lead both to reconsider what they value in love and marriage.',
    11 => 'Alice follows a white rabbit into a strange world where logic, language and everyday rules no longer make sense. Along the way she meets curious characters and discovers that growing up can be quite an adventure.',
    84 => 'Victor Frankenstein creates a living being in his pursuit of scientific knowledge. His rejection of the creature sets in motion a tragic story about loneliness, ambition and responsibility.',
    174 => 'A young man named Dorian Gray wishes that his portrait, rather than his face, would bear the marks of time and his actions. His pursuit of pleasure raises unsettling questions about beauty, morality and consequence.',
    1260 => 'Orphaned Jane Eyre seeks independence and a place to belong. As a governess at Thornfield Hall, she grows close to Mr. Rochester, while secrets threaten her hopes for love and freedom.',
    98 => 'Against the backdrop of the French Revolution, the lives of several families become entwined across London and Paris. Their story explores injustice, loyalty and sacrifice in a time of upheaval.',
    _ => 'A plot summary is not available for this book yet.',
  };
}
