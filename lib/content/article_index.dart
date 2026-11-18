import 'dart:convert';

import 'package:flutter/services.dart';

class Article {
  final int order;
  final String title;
  final String id;
  const Article(this.order, this.title, this.id);
}

class Chapter {
  final int number;
  final String name;
  final List<Article> articles;
  const Chapter(this.number, this.name, this.articles);
}

/// LeetCode 相关题目
class LeetCodeProblem {
  final String label; // "141.环形链表"
  final String url; // https://leetcode-cn.com/problems/...
  const LeetCodeProblem(this.label, this.url);
}

/// 从 markdown 中提取所有 LeetCode 链接
/// 匹配格式: [141.环形链表](https://leetcode-cn.com/problems/xxx)
List<LeetCodeProblem> extractLeetCodeLinks(String md) {
  final regex = RegExp(
      r'\[([^\]]+)\]\((https?://leetcode-cn\.com/problems/[^)]+)\)',
      caseSensitive: false);
  final seen = <String>{};
  final result = <LeetCodeProblem>[];
  for (final m in regex.allMatches(md)) {
    final label = m.group(1)!.trim();
    final url = m.group(2)!.trim();
    if (seen.add(url)) {
      result.add(LeetCodeProblem(label, url));
    }
  }
  return result;
}

/// 从 markdown 中提取所有代码块（```lang ... ```）
List<CodeBlock> extractCodeBlocks(String md) {
  final regex = RegExp(r'```(\w+)?\n([\s\S]*?)```');
  final result = <CodeBlock>[];
  for (final m in regex.allMatches(md)) {
    final lang = m.group(1) ?? '';
    final code = m.group(2)!.trim();
    if (code.isNotEmpty) {
      result.add(CodeBlock(lang, code));
    }
  }
  return result;
}

class CodeBlock {
  final String lang;
  final String code;
  const CodeBlock(this.lang, this.code);
}

List<Chapter> parseIndexJson(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  final chapters = (map['chapters'] as List).map((c) {
    final articles = (c['articles'] as List)
        .map((a) =>
            Article(a['order'] as int, a['title'] as String, a['id'] as String))
        .toList();
    return Chapter(c['number'] as int, c['name'] as String, articles);
  }).toList();
  chapters.sort((a, b) => a.number.compareTo(b.number));
  return chapters;
}

Future<List<Chapter>> loadChapters({AssetBundle? bundle}) async =>
    parseIndexJson(
        await (bundle ?? rootBundle).loadString('assets/content/index.json'));

Future<String> loadArticleMd(String articleId, {AssetBundle? bundle}) async =>
    (bundle ?? rootBundle).loadString('assets/content/$articleId');
