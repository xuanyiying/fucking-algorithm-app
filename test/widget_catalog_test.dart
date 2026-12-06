import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/data/library_notifier.dart';
import 'package:algorithm_book_app/ui/catalog/catalog_page.dart';
import 'widget_fake_store.dart';

Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  late FakeLibraryStore store;
  late LibraryNotifier notifier;
  late FakeIndexBundle bundle;
  setUp(() {
    store = FakeLibraryStore();
    notifier = LibraryNotifier();
    bundle = FakeIndexBundle({
      'assets/content/index.json': testIndexRaw,
      'assets/content/第1章-核心套路篇/1.1-框架思维.md': '正文',
      'assets/content/第1章-核心套路篇/1.2-动态规划框架.md': '正文',
    });
  });

  testWidgets('目录页显示章节与文章数', (tester) async {
    await tester.pumpWidget(
        host(CatalogPage(bundle: bundle, store: store, notifier: notifier)));
    await tester.pumpAndSettle();
    expect(find.text('核心套路篇'), findsOneWidget);
    // 页内标题也会显示总篇数，这里精确匹配章节卡片上的计数
    expect(find.text('2 篇 · 已读 0'), findsOneWidget);
  });

  testWidgets('有阅读记录时显示继续阅读卡片', (tester) async {
    final chapters = await loadTestChapters();
    await store.saveProgress(chapters.first.articles.first.id, 0.4, false);
    await tester.pumpWidget(
        host(CatalogPage(bundle: bundle, store: store, notifier: notifier)));
    await tester.pumpAndSettle();
    expect(find.text('继续阅读'), findsOneWidget);
    expect(find.textContaining('40%'), findsOneWidget);
  });

  testWidgets('目录树原地展开章节，点击文章进入阅读页', (tester) async {
    final chapters = await loadTestChapters();
    await store.saveProgress(chapters.first.articles.first.id, 1.0, true);
    await tester.pumpWidget(
        host(CatalogPage(bundle: bundle, store: store, notifier: notifier)));
    await tester.pumpAndSettle();
    // 展开前不显示文章，点击章节标题原地展开
    expect(find.text('动态规划框架'), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsNothing);
    await tester.tap(find.text('核心套路篇'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    // 点击文章进入阅读页
    await tester.tap(find.text('动态规划框架'));
    await tester.pumpAndSettle();
    expect(find.textContaining('正文'), findsWidgets);
  });
}
