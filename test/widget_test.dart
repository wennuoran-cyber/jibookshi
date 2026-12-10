import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:meetbooks_v2/providers/reading_provider.dart';
import 'package:meetbooks_v2/screens/bookshelf_screen.dart';

void main() {
  testWidgets('BookshelfScreen renders default category title', (WidgetTester tester) async {
    final provider = ReadingProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: BookshelfScreen()),
      ),
    );
    expect(find.text('전체 도서'), findsOneWidget);
  });
}
