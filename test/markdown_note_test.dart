import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/ui/notes/markdown_note_view.dart';

void main() {
  testWidgets('Markdown 笔记渲染标题、列表与加粗', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: MarkdownNoteView(
          content: '# 笔记标题\n\n- 列表项一\n- 列表项二\n\n**加粗文字**',
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('笔记标题'), findsOneWidget);
    expect(find.text('列表项一'), findsOneWidget);
    expect(find.text('列表项二'), findsOneWidget);
    expect(find.text('加粗文字'), findsOneWidget);
  });

  testWidgets('空内容显示占位', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: MarkdownNoteView(content: '   ')),
    ));
    await tester.pumpAndSettle();

    expect(find.text('（空）'), findsOneWidget);
  });
}
