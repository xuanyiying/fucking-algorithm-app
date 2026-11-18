import 'package:flutter/services.dart';

import 'article_index.dart';

/// 聚合所有文章中提到的 LeetCode 题目，建立搜索索引
class LeetCodeIndex {
  final LeetCodeProblem problem;
  final Article article;
  final Chapter chapter;

  const LeetCodeIndex({
    required this.problem,
    required this.article,
    required this.chapter,
  });

  /// 从所有章节的所有文章中构建完整索引
  static Future<List<LeetCodeIndex>> build({
    required AssetBundle bundle,
  }) async {
    final chapters = await loadChapters(bundle: bundle);
    final list = <LeetCodeIndex>[];
    for (final chapter in chapters) {
      for (final article in chapter.articles) {
        String md;
        try {
          md = await loadArticleMd(article.id, bundle: bundle);
        } catch (_) {
          continue;
        }
        final problems = extractLeetCodeLinks(md);
        for (final p in problems) {
          list.add(LeetCodeIndex(
            problem: p,
            article: article,
            chapter: chapter,
          ));
        }
      }
    }
    return list;
  }

  /// 按关键词搜索（匹配题号、标题、文章、章节）
  static List<LeetCodeIndex> search(
      List<LeetCodeIndex> index, String query) {
    if (query.isEmpty) return index;
    final q = query.toLowerCase().trim();
    return index.where((item) {
      return item.problem.label.toLowerCase().contains(q) ||
          item.problem.url.toLowerCase().contains(q) ||
          item.article.title.toLowerCase().contains(q) ||
          item.chapter.name.toLowerCase().contains(q) ||
          _extractProblemNumber(item.problem.label)?.contains(q) == true;
    }).toList();
  }

  static String? _extractProblemNumber(String label) {
    // "42.接雨水" → "42"
    final match = RegExp(r'^(\d+)').firstMatch(label.trim());
    return match?.group(1);
  }
}
