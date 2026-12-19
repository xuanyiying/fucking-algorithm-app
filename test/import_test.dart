import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/content/article_index.dart';
import 'package:algorithm_book_app/content/import_service.dart';
import 'package:algorithm_book_app/data/library_notifier.dart';
import 'package:algorithm_book_app/data/models.dart';
import 'package:algorithm_book_app/ui/reader/reader_page.dart';
import 'widget_fake_store.dart';

void main() {
  test('导入结果提示区分不同情况', () {
    expect(const ImportResult(imported: 0, failed: 0).message, '未选择文件');
    expect(const ImportResult(imported: 0, failed: 2).message,
        '2 个文件无法读取或格式不支持');
    expect(const ImportResult(imported: 1, failed: 0).message, '已导入 1 篇文章');
    expect(const ImportResult(imported: 1, failed: 1).message,
        '已导入 1 篇，1 个文件读取失败');
  });

  test('导入文章可存取并按文件名查找', () async {
    final store = FakeLibraryStore();
    await store.addImportedArticle(
      title: '我的笔记',
      fileName: 'notes.md',
      content: '# 我的笔记\n\n正文',
    );

    final list = await store.importedArticles();
    expect(list, hasLength(1));
    expect(list.first.title, '我的笔记');
    final id = list.first.id;
    expect(id, startsWith(importedArticleIdPrefix));

    final found = await store.findImportedByFileName('notes.md');
    expect(found?.id, id);
    expect(await store.importedContent(id), contains('正文'));

    await store.deleteImportedArticle(id);
    expect(await store.importedArticles(), isEmpty);
    expect(await store.importedContent(id), isNull);
  });

  testWidgets('阅读器可渲染导入的文章内容', (tester) async {
    final store = FakeLibraryStore();
    await store.addImportedArticle(
      title: '导入文章',
      fileName: 'article.md',
      content: '# 导入文章\n\n这是来自外部文件的正文。',
    );
    final id = (await store.importedArticles()).first.id;

    await tester.pumpWidget(MaterialApp(
      home: ReaderPage(
        article: Article(0, '导入文章', id),
        bundle: FakeIndexBundle({}),
        store: store,
        notifier: LibraryNotifier(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('导入文章'), findsWidgets);
    expect(find.textContaining('来自外部文件的正文'), findsOneWidget);
  });
}
