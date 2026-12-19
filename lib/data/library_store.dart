import 'models.dart';

abstract class LibraryStore {
  Future<void> init();
  Future<ReadProgress?> getProgress(String articleId);
  Future<void> saveProgress(String articleId, double scrollRatio, bool isRead);
  Future<ReadProgress?> latestRead();
  Future<bool> isBookmarked(String articleId);
  Future<void> toggleBookmark(String articleId);
  Future<List<Bookmark>> bookmarks();
  Future<List<Note>> notesFor(String articleId);
  Future<void> addNote(String articleId, String content);
  Future<void> deleteNote(int id);

  // 学习打卡
  Future<void> checkin(String date); // yyyy-MM-dd
  Future<bool> isCheckedIn(String date);
  Future<Set<String>> checkinsInMonth(int year, int month);
  Future<int> currentStreak();
  Future<int> totalCheckins();

  // 代码片段 / 模板收藏
  Future<List<CodeSnippet>> snippets();
  Future<int> addSnippet({
    required String title,
    required String language,
    required String code,
    String? sourceArticleId,
    bool isBuiltIn = false,
  });
  Future<void> deleteSnippet(int id);
  Future<void> ensureBuiltInSnippets(List<CodeSnippet> builtIns);

  // 导入的 Markdown 文章
  Future<List<ImportedArticle>> importedArticles();
  Future<String?> importedContent(String id);
  Future<ImportedArticle?> findImportedByFileName(String fileName);
  Future<int> addImportedArticle({
    required String title,
    required String fileName,
    required String content,
  });
  Future<void> deleteImportedArticle(String id);

  // LeetCode 题目收藏
  Future<List<LeetCodeFavorite>> problemFavorites();
  Future<bool> isProblemFavorited(String url);
  Future<void> toggleProblemFavorite({
    required String url,
    required String label,
  });
}
