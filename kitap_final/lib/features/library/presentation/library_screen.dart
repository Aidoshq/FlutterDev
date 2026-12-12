import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../catalogue/presentation/book_cover.dart';
import '../domain/library_entry.dart';
import 'library_model.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LibraryModel>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox.shrink(),
                  const SizedBox.shrink(),
                  const SizedBox(height: 24),
                  _statistics(model),
                  const SizedBox(height: 24),
                  if (model.errorMessage != null)
                    Text(
                      model.errorMessage ?? '',
                      style: const TextStyle(color: Colors.red),
                    ),
                  Expanded(child: _body(context, model)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statistics(LibraryModel model) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.mint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(child: _stat('${model.totalBooks}', 'Books')),
          Expanded(child: _stat('${model.readingBooks}', 'Reading')),
          Expanded(child: _stat('${model.finishedBooks}', 'Finished')),
        ],
      ),
    );
  }

  Widget _stat(String number, String label) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 28,
            color: AppTheme.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.black),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, LibraryModel model) {
    return switch (model.state) {
      LibraryState.loading => const Center(child: CircularProgressIndicator()),
      LibraryState.empty => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories_outlined, size: 72),
            SizedBox(height: 20),
            Text(
              'Your library is empty',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Discover books on the Home tab.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      LibraryState.error => Center(
        child: FilledButton(
          onPressed: model.busy ? null : model.load,
          child: const Text('Retry'),
        ),
      ),
      LibraryState.content => ListView.separated(
        itemCount: model.entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          return _bookCard(context, model, model.entries[index]);
        },
      ),
    };
  }

  Widget _bookCard(
    BuildContext context,
    LibraryModel model,
    LibraryEntry entry,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              BookCover(book: entry.book, width: 80, height: 120),
              const SizedBox(width: 16),
              Expanded(child: _bookInfo(entry)),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: entry.progress,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: AppTheme.mint,
            color: const Color(0xFF526D4C),
          ),
          const SizedBox(height: 12),
          _actions(context, model, entry),
        ],
      ),
    );
  }

  Widget _bookInfo(LibraryEntry entry) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          entry.book.title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(entry.book.author),
        const SizedBox(height: 12),
        Text('${entry.pagesRead} / ${entry.book.pages} pages'),
        Text(
          '${(entry.progress * 100).round()}% completed',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _actions(
    BuildContext context,
    LibraryModel model,
    LibraryEntry entry,
  ) {
    return Row(
      children: [
        Expanded(
          child: FilledButton(
            onPressed: model.busy
                ? null
                : () => _editProgress(context, model, entry),
            child: Text(entry.isFinished ? 'Finished' : 'Update progress'),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: model.busy
              ? null
              : () => _deleteBook(context, model, entry),
          icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
          tooltip: 'Remove book',
        ),
      ],
    );
  }

  Future<void> _editProgress(
    BuildContext context,
    LibraryModel model,
    LibraryEntry entry,
  ) async {
    final formKey = GlobalKey<FormState>();

    String value = entry.pagesRead.toString();

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reading progress'),
          content: Form(
            key: formKey,
            child: TextFormField(
              initialValue: value,
              keyboardType: TextInputType.number,
              onChanged: (text) => value = text,
              decoration: InputDecoration(
                labelText: 'Pages read',
                helperText: 'Maximum: ${entry.book.pages}',
              ),
              validator: (text) {
                final pages = int.tryParse(text ?? '');

                if (pages == null || pages < 0 || pages > entry.book.pages) {
                  return 'Enter valid page count';
                }

                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() == true) {
                  Navigator.pop(dialogContext, int.tryParse(value));
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null && context.mounted) {
      await model.updateProgress(entry, result);
    }
  }

  Future<void> _deleteBook(
    BuildContext context,
    LibraryModel model,
    LibraryEntry entry,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove book?'),
          content: Text('Remove "${entry.book.title}" from your library?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await model.removeBook(entry.book.id);
    }
  }
}
