import '../../../core/env.dart';

import 'package:flutter/material.dart';

import '../domain/book.dart';
import 'local_covers.dart';

class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.width = 90,
    this.height = 130,
  });

  final Book book;
  final double width;
  final double height;

  static const useFakes = Env.useFakes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(2, 3)),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(6), child: _cover()),
    );
  }

  Widget _cover() {
    final id = book.gutenbergId;

    if (id != null && localGutenbergCovers.contains(id)) {
      return Image.asset(
        'assets/images/pg$id.jpg',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }

    final isbn = book.isbn;

    if (isbn != null && localCoverIsbns.contains(isbn)) {
      return Image.asset(
        'assets/images/$isbn.jpg',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }

    final url = book.coverUrl;

    if (useFakes || url == null) {
      return _placeholder();
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      frameBuilder: (_, child, frame, sync) {
        return sync || frame != null ? child : _placeholder();
      },
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  String _formatTitle(String title) {
    final words = title.trim().split(RegExp(r'\s+'));
    final lines = <String>[];

    String currentLine = '';

    for (final word in words) {
      final candidate = currentLine.isEmpty ? word : '$currentLine $word';

      if (candidate.length > 12 && currentLine.isNotEmpty) {
        lines.add(currentLine);
        currentLine = word;
      } else {
        currentLine = candidate;
      }
    }

    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines.join('\n');
  }

  Widget _placeholder() {
    const colors = [
      Color(0xFF34463B),
      Color(0xFF69473D),
      Color(0xFF34476A),
      Color(0xFF765C35),
      Color(0xFF655475),
    ];

    final index =
        book.title.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
        colors.length;

    return Container(
      color: colors[index],
      padding: const EdgeInsets.all(6),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(border: Border.all(color: Colors.white38)),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _formatTitle(book.title),
              textAlign: TextAlign.center,
              softWrap: false,
              semanticsLabel: book.title,
              style: TextStyle(
                color: const Color(0xFFF5F0E5),
                fontFamily: 'serif',
                fontSize: width * 0.15,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
