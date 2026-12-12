import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/reader_repository.dart';
import '../domain/reader_highlight.dart';
import 'reader_model.dart';

class ReaderScreen extends StatelessWidget {
  const ReaderScreen({
    super.key,
    required this.repository,
    this.title = 'Pride and Prejudice',
    this.author = 'Jane Austen',
  });
  final ReaderRepository repository;
  final String title;
  final String author;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ReaderModel(repository)..load(),
    child: _ReaderView(title: title, author: author),
  );
}

class _ReaderView extends StatefulWidget {
  const _ReaderView({required this.title, required this.author});
  final String title;
  final String author;

  @override
  State<_ReaderView> createState() => _ReaderViewState();
}

class _ReaderViewState extends State<_ReaderView> {
  static const _ink = Color(0xFF151713);
  static const _mint = Color(0xFF97B78D);
  int _markerColor = ReaderHighlight.defaultColor;
  bool _markerActive = false;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ReaderModel>();
    final (background, foreground) = switch (model.theme) {
      ReaderTheme.paper => (const Color(0xFFFBFAF6), const Color(0xFF20221F)),
      ReaderTheme.sepia => (const Color(0xFFF3EBD9), const Color(0xFF49382B)),
      ReaderTheme.night => (const Color(0xFF20221F), const Color(0xFFECE9E0)),
    };
    return Theme(
      data: ThemeData(
        brightness: model.theme == ReaderTheme.night
            ? Brightness.dark
            : Brightness.light,
        colorSchemeSeed: _mint,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  _header(context, model, foreground),
                  Expanded(child: _body(context, model, foreground)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, ReaderModel model, Color foreground) {
    final ready = model.state == ReaderState.content && !model.saving;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _headerButton(
            label: 'Back',
            icon: Icons.chevron_left_rounded,
            foreground: foreground,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'kitap. / read',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: foreground.withValues(alpha: .7),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _headerButton(
            label: model.isBookmarked
                ? 'Remove bookmark'
                : 'Bookmark this page',
            icon: model.isBookmarked
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            foreground: foreground,
            onPressed: ready ? model.toggleBookmark : null,
            selected: model.isBookmarked,
          ),
        ],
      ),
    );
  }

  Widget _headerButton({
    required String label,
    required IconData icon,
    required Color foreground,
    required VoidCallback? onPressed,
    bool selected = false,
  }) {
    return SizedBox.square(
      dimension: 48,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: selected ? _mint : foreground.withValues(alpha: .07),
          foregroundColor: selected ? _ink : foreground,
          disabledBackgroundColor: foreground.withValues(alpha: .04),
          disabledForegroundColor: foreground.withValues(alpha: .30),
          shape: CircleBorder(
            side: BorderSide(color: foreground.withValues(alpha: .10)),
          ),
          padding: EdgeInsets.zero,
        ),
        icon: Icon(icon, size: 22),
      ),
    );
  }

  Widget _roundButton(
    String label,
    IconData icon,
    Color foreground,
    VoidCallback? action, {
    bool selected = false,
  }) => IconButton(
    tooltip: label,
    onPressed: action,
    style: IconButton.styleFrom(
      backgroundColor: selected ? _mint : foreground.withValues(alpha: .08),
      foregroundColor: selected ? _ink : foreground,
      minimumSize: const Size(46, 46),
    ),
    icon: Icon(icon, size: 22),
  );

  Widget _body(BuildContext context, ReaderModel model, Color foreground) =>
      switch (model.state) {
        ReaderState.loading => const Center(child: CircularProgressIndicator()),
        ReaderState.empty => const Center(
          child: Text('This book has no readable text.'),
        ),
        ReaderState.error => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Book text is not installed.'),
              FilledButton(onPressed: model.load, child: const Text('Retry')),
            ],
          ),
        ),
        ReaderState.content => Column(
          children: [
            Expanded(child: _page(model, foreground)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: _controls(context, model, foreground),
            ),
          ],
        ),
      };

  Widget _page(ReaderModel model, Color foreground) {
    final chapter = model.chapter;
    final first = chapter?.page == model.index || model.index == 0;
    return SingleChildScrollView(
      key: ValueKey(model.index),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (first) ...[
            Text(
              chapter?.title ?? 'Reading',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground,
                fontFamily: 'serif',
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.author,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground.withValues(alpha: .65),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 26),
          ] else ...[
            Text(
              chapter?.title ?? 'Reading',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground.withValues(alpha: .55),
                fontSize: 11,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 14),
          ],
          _readingText(model, foreground),
        ],
      ),
    );
  }

  Widget _controls(BuildContext context, ReaderModel model, Color foreground) =>
      Column(
        children: [
          if (model.bookmarkError)
            Text(
              'Reading data could not be saved. Try again.',
              style: TextStyle(color: foreground),
            ),
          if (_markerActive) _markerHint(foreground),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: model.progress,
              minHeight: 3,
              color: _mint,
              backgroundColor: foreground.withValues(alpha: .10),
            ),
          ),
          Row(
            children: [
              _roundButton(
                'Previous page',
                Icons.chevron_left_rounded,
                foreground,
                model.saving || model.index == 0
                    ? null
                    : () => model.goTo(model.index - 1),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      'Page ${model.index + 1} of ${model.total}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${(model.progress * 100).floor()}% completed',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: foreground.withValues(alpha: .65),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              _roundButton(
                'Next page',
                Icons.chevron_right_rounded,
                foreground,
                model.saving || model.index + 1 >= model.total
                    ? null
                    : () => model.goTo(model.index + 1),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _toolbar(context, model),
        ],
      );

  Widget _markerHint(Color foreground) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(Icons.edit_rounded, color: foreground, size: 17),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Hold a word, select text, then tap Highlight.',
            style: TextStyle(color: foreground, fontSize: 11),
          ),
        ),
        IconButton(
          tooltip: 'Exit marker mode',
          onPressed: () => setState(() => _markerActive = false),
          icon: Icon(Icons.close_rounded, color: foreground, size: 18),
        ),
      ],
    ),
  );

  Widget _toolbar(BuildContext context, ReaderModel model) => Container(
    decoration: BoxDecoration(
      color: _ink,
      borderRadius: BorderRadius.circular(24),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
    child: Row(
      children: [
        _tool(
          'Contents',
          Icons.format_list_bulleted_rounded,
          model.saving ? null : () => _contents(context, model),
        ),
        _tool(
          'Marker',
          Icons.edit_rounded,
          model.saving ? null : () => _marker(context, model),
          selected: _markerActive,
          accent: Color(_markerColor),
        ),
        _tool('Theme', Icons.light_mode_outlined, model.nextTheme),
        _tool('Text', Icons.text_fields_rounded, () => _font(context, model)),
      ],
    ),
  );

  Widget _tool(
    String label,
    IconData icon,
    VoidCallback? action, {
    bool selected = false,
    Color accent = _mint,
  }) => Expanded(
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: action,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 39,
                height: 34,
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: .25)
                      : Colors.white.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: action == null
                      ? Colors.white38
                      : accent == _mint && !selected
                      ? Colors.white
                      : accent,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: action == null ? Colors.white38 : Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _marker(BuildContext context, ReaderModel model) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Highlight',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a color, then hold a word and select a passage. Tap Highlight to save it.',
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < ReaderHighlight.colors.length; i++)
                    _swatch(
                      sheet,
                      ReaderHighlight.colors[i],
                      ['Yellow', 'Sage', 'Pink', 'Blue'][i],
                    ),
                ],
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(sheet, -1),
                icon: const Icon(Icons.bookmarks_outlined),
                label: Text('Saved highlights (${model.highlights.length})'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || !context.mounted || selected == null) return;
    if (selected == -1) {
      await _highlights(context, model);
    } else {
      setState(() {
        _markerColor = selected;
        _markerActive = true;
      });
    }
  }

  Widget _swatch(BuildContext sheet, int color, String label) => Tooltip(
    message: label,
    child: Semantics(
      label: label,
      selected: color == _markerColor,
      button: true,
      child: InkWell(
        onTap: () => Navigator.pop(sheet, color),
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Color(color),
            shape: BoxShape.circle,
            border: Border.all(
              color: color == _markerColor ? _ink : Colors.black12,
              width: 2,
            ),
          ),
          child: color == _markerColor
              ? const Icon(Icons.check_rounded, color: _ink)
              : null,
        ),
      ),
    ),
  );

  Future<void> _contents(BuildContext context, ReaderModel model) async {
    final page = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .76,
          child: Column(
            children: [
              const Text(
                'Contents',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: () => Navigator.pop(sheet, -1),
                icon: const Icon(Icons.bookmarks_outlined),
                label: const Text('Saved bookmarks'),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: model.chapters.length,
                  itemBuilder: (_, i) {
                    final chapter = model.chapters[i];
                    return ListTile(
                      title: Text(chapter.title),
                      subtitle: Text('Section ${chapter.page + 1}'),
                      selected: model.chapter == chapter,
                      trailing: model.chapter == chapter
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(sheet, chapter.page),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (page != null && context.mounted) {
      if (page == -1) {
        await _saved(context, model);
      } else {
        await model.goTo(page);
      }
    }
  }

  Future<void> _saved(BuildContext context, ReaderModel model) async {
    final bookmarks = model.marks.where((item) => item.bookmarked).toList();
    final page = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .72,
          child: Column(
            children: [
              const Text(
                'Saved places',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: bookmarks.isEmpty
                    ? const Center(child: Text('No bookmarks yet.'))
                    : ListView.builder(
                        itemCount: bookmarks.length,
                        itemBuilder: (_, i) {
                          final mark = bookmarks[i];
                          return ListTile(
                            leading: const Icon(Icons.bookmark),
                            title: Text('Page ${mark.page + 1}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pop(sheet, mark.page),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
    if (page != null && context.mounted) await model.goTo(page);
  }

  Widget _readingText(ReaderModel model, Color foreground) {
    final page = model.index;
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final item in model.pageHighlights) {
      final start = item.start < cursor ? cursor : item.start;
      if (item.end <= start) continue;
      if (start > cursor) {
        spans.add(TextSpan(text: model.text.substring(cursor, start)));
      }
      spans.add(
        TextSpan(
          text: model.text.substring(start, item.end),
          style: TextStyle(
            backgroundColor: Color(item.color),
            color: const Color(0xFF25231C),
          ),
        ),
      );
      cursor = item.end;
    }
    if (cursor < model.text.length) {
      spans.add(TextSpan(text: model.text.substring(cursor)));
    }
    return SelectableText.rich(
      TextSpan(children: spans),
      style: TextStyle(
        color: foreground,
        fontFamily: 'serif',
        fontSize: model.fontSize,
        height: 1.65,
      ),
      contextMenuBuilder: (context, editable) {
        final selection = editable.textEditingValue.selection;
        return AdaptiveTextSelectionToolbar.buttonItems(
          anchors: editable.contextMenuAnchors,
          buttonItems: [
            if (selection.isValid && !selection.isCollapsed && !model.saving)
              ContextMenuButtonItem(
                label: 'Highlight',
                onPressed: () {
                  ContextMenuController.removeAny();
                  if (model.index == page) {
                    model.addHighlight(
                      selection.start,
                      selection.end,
                      color: _markerColor,
                    );
                  }
                },
              ),
            ...editable.contextMenuButtonItems,
          ],
        );
      },
    );
  }

  Future<void> _highlights(BuildContext context, ReaderModel model) async {
    final selected = await showModalBottomSheet<ReaderHighlight>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .7,
          child: Column(
            children: [
              const Text(
                'Highlights',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
              ),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Long-press text, select a phrase and tap Highlight.',
                  textAlign: TextAlign.center,
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: model,
                  builder: (context, _) {
                    final items = model.highlights;
                    if (items.isEmpty) {
                      return const Center(
                        child: Text('No highlighted text yet.'),
                      );
                    }
                    return ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final item = items[i];
                        return ListTile(
                          leading: Icon(
                            Icons.edit_rounded,
                            color: Color(item.color),
                          ),
                          title: Text(
                            model.highlightText(item),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('Page ${item.page + 1}'),
                          onTap: () => Navigator.pop(sheet, item),
                          trailing: IconButton(
                            tooltip: 'Remove highlight',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: model.saving
                                ? null
                                : () => _removeHighlight(context, model, item),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && context.mounted) await model.goTo(selected.page);
  }

  Future<void> _removeHighlight(
    BuildContext context,
    ReaderModel model,
    ReaderHighlight item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Remove highlight?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await model.removeHighlight(item);
  }

  Future<void> _font(BuildContext context, ReaderModel model) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: StatefulBuilder(
          builder: (context, setState) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Text size'),
                Slider(
                  value: model.fontSize,
                  min: 14,
                  max: 28,
                  divisions: 7,
                  label: '${model.fontSize.round()}',
                  onChanged: (value) {
                    model.changeFont(value - model.fontSize);
                    setState(() {});
                  },
                ),
                Text(
                  'Your next chapter starts here.',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: model.fontSize,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
