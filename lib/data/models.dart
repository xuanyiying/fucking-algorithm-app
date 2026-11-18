class ReadProgress {
  final String articleId;
  final double scrollRatio;
  final bool isRead;
  final int updatedAt; // epoch millis
  const ReadProgress(this.articleId, this.scrollRatio, this.isRead, this.updatedAt);
}

class Bookmark {
  final String articleId;
  final int createdAt;
  const Bookmark(this.articleId, this.createdAt);
}

class Note {
  final int id;
  final String articleId;
  final String content;
  final int createdAt;
  const Note(this.id, this.articleId, this.content, this.createdAt);
}

/// 收藏的代码片段 / 算法模板
class CodeSnippet {
  final int id;
  final String title;
  final String language;
  final String code;
  final String? sourceArticleId; // 来自哪篇文章（内置模板为 null）
  final bool isBuiltIn; // 是否是内置模板
  final int createdAt;
  const CodeSnippet({
    required this.id,
    required this.title,
    required this.language,
    required this.code,
    this.sourceArticleId,
    this.isBuiltIn = false,
    required this.createdAt,
  });
}

/// 收藏的 LeetCode 题目
class LeetCodeFavorite {
  final String url;
  final String label; // "42.接雨水"
  final int createdAt;
  const LeetCodeFavorite({
    required this.url,
    required this.label,
    required this.createdAt,
  });
}
