import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitap_final/features/catalogue/domain/book.dart';
import 'package:kitap_final/features/catalogue/presentation/book_cover.dart';

void main() {
  testWidgets('Book cover displays correctly', (tester) async {
    const book = Book(
      id: 'test-book',
      title: 'Test Book',
      author: 'Test Author',
      pages: 100,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BookCover(book: book)),
      ),
    );

    expect(find.byType(BookCover), findsOneWidget);
    expect(find.text('Test Book'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
