import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/content/article_index.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('真实打包索引：5 章 106 篇，可加载正文', () async {
    final chapters = await loadChapters();
    expect(chapters.length, 5);
    final total =
        chapters.fold<int>(0, (s, c) => s + c.articles.length);
    expect(total, 106);
    final md = await loadArticleMd(chapters.first.articles.first.id);
    expect(md, contains('框架思维'));
  });

  test('解析 index.json 并按章号排序', () {
    const raw = '''
{"chapters": [
  {"number": 2, "name": "动态规划系列", "dir": "第2章-动态规划系列", "articles": [
    {"order": 1, "title": "最长递增子序列", "file": "2.1-最长递增子序列.md",
     "id": "第2章-动态规划系列/2.1-最长递增子序列.md"}]},
  {"number": 1, "name": "核心套路篇", "dir": "第1章-核心套路篇", "articles": [
    {"order": 1, "title": "学习算法和刷题的框架思维", "file": "1.1-学习算法和刷题的框架思维.md",
     "id": "第1章-核心套路篇/1.1-学习算法和刷题的框架思维.md"}]}
]}''';
    final chapters = parseIndexJson(raw);
    expect(chapters.length, 2);
    expect(chapters.first.number, 1);
    expect(chapters.first.articles.first.title, '学习算法和刷题的框架思维');
    expect(chapters.first.articles.first.id,
        '第1章-核心套路篇/1.1-学习算法和刷题的框架思维.md');
  });
}
