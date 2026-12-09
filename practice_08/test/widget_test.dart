import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_list/main.dart';
import 'package:reading_list/models/book.dart';

void main() {
  test('book model and collections', () {
    expect(totalPages(seed), 1220);
    expect(unread(seed).length, 4);
    expect(authors([...seed, seed.first]).length, 5);
    final book = Book.fromMap({'title': 'X', 'author': 'Y', 'pages': 10});
    expect(book.year, isNull);
    expect(book.read, isFalse);
    expect(book.toString(), 'X — Y, 10 pp.');
  });

  testWidgets('filter and toggle update count', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Reading list (5)'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Unread'));
    await tester.pumpAndSettle();
    expect(find.text('Reading list (4)'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('Reading list (3)'), findsOneWidget);
  });

  testWidgets('form validates and returns a book', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byTooltip('Add book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('At least 2 characters'), findsOneWidget);
    expect(find.text('Author is required'), findsOneWidget);
    expect(find.text('A whole number above 0'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'New book');
    await tester.enterText(fields.at(1), 'New author');
    await tester.enterText(fields.at(2), '100');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Reading list (6)'), findsOneWidget);
    expect(find.text('1320'), findsOneWidget);
  });
}
