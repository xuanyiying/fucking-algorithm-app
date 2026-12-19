import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:algorithm_book_app/content/article_index.dart';
import 'package:algorithm_book_app/data/library_store.dart';
import 'package:algorithm_book_app/data/models.dart';

class FakeLibraryStore implements LibraryStore {
  final Map<String, ReadProgress> progress = {};
  final Set<String> bookmarkIds = {};
  final Map<int, Note> notes = {};
  final Set<String> _checkins = {};
  final List<CodeSnippet> snippetsList = [];
  final Map<String, LeetCodeFavorite> problemFavMap = {};
  final List<ImportedArticle> importedList = [];
  var noteSeq = 1;
  var snippetSeq = 1;

  @override
  Future<void> init() async {}

  @override
  Future<ReadProgress?> getProgress(String articleId) async =>
      progress[articleId];

  @override
  Future<void> saveProgress(
      String articleId, double scrollRatio, bool isRead) async {
    progress[articleId] = ReadProgress(articleId, scrollRatio, isRead,
        DateTime.now().millisecondsSinceEpoch);
  }

  @override
  Future<ReadProgress?> latestRead() async {
    ReadProgress? best;
    for (final p in progress.values) {
      if (best == null || p.updatedAt > best.updatedAt) best = p;
    }
    return best;
  }

  @override
  Future<bool> isBookmarked(String articleId) async =>
      bookmarkIds.contains(articleId);

  @override
  Future<void> toggleBookmark(String articleId) async =>
      bookmarkIds.contains(articleId)
          ? bookmarkIds.remove(articleId)
          : bookmarkIds.add(articleId);

  @override
  Future<List<Bookmark>> bookmarks() async =>
      bookmarkIds.map((id) => Bookmark(id, 0)).toList();

  @override
  Future<List<Note>> notesFor(String articleId) async =>
      notes.values.where((n) => n.articleId == articleId).toList();

  @override
  Future<void> addNote(String articleId, String content) async {
    notes[noteSeq] =
        Note(noteSeq++, articleId, content, DateTime.now().millisecondsSinceEpoch);
  }

  @override
  Future<void> deleteNote(int id) async => notes.remove(id);

  @override
  Future<void> checkin(String date) async => _checkins.add(date);

  @override
  Future<bool> isCheckedIn(String date) async => _checkins.contains(date);

  @override
  Future<Set<String>> checkinsInMonth(int year, int month) async {
    final prefix = '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    return _checkins.where((d) => d.startsWith(prefix)).toSet();
  }

  @override
  Future<int> currentStreak() async {
    if (_checkins.isEmpty) return 0;
    var streak = 0;
    var d = DateTime.now();
    final today = _fmt(d);
    if (!_checkins.contains(today)) {
      d = d.subtract(const Duration(days: 1));
    }
    while (_checkins.contains(_fmt(d))) {
      streak++;
      d = d.subtract(const Duration(days: 1));
    }
    return streak;
  }

  @override
  Future<int> totalCheckins() async => _checkins.length;

  String _fmt(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Future<List<CodeSnippet>> snippets() async => List.unmodifiable(snippetsList);

  @override
  Future<int> addSnippet({
    required String title,
    required String language,
    required String code,
    String? sourceArticleId,
    bool isBuiltIn = false,
  }) async {
    final id = snippetSeq++;
    snippetsList.add(CodeSnippet(
      id: id,
      title: title,
      language: language,
      code: code,
      sourceArticleId: sourceArticleId,
      isBuiltIn: isBuiltIn,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    return id;
  }

  @override
  Future<void> deleteSnippet(int id) async {
    snippetsList.removeWhere((s) => s.id == id);
  }

  @override
  Future<void> ensureBuiltInSnippets(List<CodeSnippet> builtIns) async {
    for (final s in builtIns) {
      if (!snippetsList.any((existing) =>
          existing.isBuiltIn && existing.title == s.title && existing.code == s.code)) {
        snippetsList.add(CodeSnippet(
          id: snippetSeq++,
          title: s.title,
          language: s.language,
          code: s.code,
          sourceArticleId: s.sourceArticleId,
          isBuiltIn: true,
          createdAt: s.createdAt,
        ));
      }
    }
  }

  @override
  Future<List<ImportedArticle>> importedArticles() async =>
      List.unmodifiable(importedList.reversed);

  @override
  Future<String?> importedContent(String id) async {
    for (final a in importedList) {
      if (a.id == id) return a.content;
    }
    return null;
  }

  @override
  Future<ImportedArticle?> findImportedByFileName(String fileName) async {
    for (final a in importedList) {
      if (a.fileName == fileName) return a;
    }
    return null;
  }

  @override
  Future<int> addImportedArticle({
    required String title,
    required String fileName,
    required String content,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = '$importedArticleIdPrefix${now}_${fileName.hashCode}';
    importedList.add(ImportedArticle(
      id: id,
      title: title,
      fileName: fileName,
      content: content,
      createdAt: now,
    ));
    return importedList.length;
  }

  @override
  Future<void> deleteImportedArticle(String id) async {
    importedList.removeWhere((a) => a.id == id);
  }

  @override
  Future<List<LeetCodeFavorite>> problemFavorites() async =>
      problemFavMap.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<bool> isProblemFavorited(String url) async =>
      problemFavMap.containsKey(url);

  @override
  Future<void> toggleProblemFavorite({
    required String url,
    required String label,
  }) async {
    if (problemFavMap.containsKey(url)) {
      problemFavMap.remove(url);
    } else {
      problemFavMap[url] = LeetCodeFavorite(
        url: url,
        label: label,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
    }
  }
}

class FakeIndexBundle extends CachingAssetBundle {
  final Map<String, String> files;
  FakeIndexBundle(this.files);

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      files[key] ?? (throw FlutterError('missing asset: $key'));

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(await loadString(key)));
    return ByteData.sublistView(bytes);
  }
}

const testIndexRaw = '''
{"chapters": [{"number": 1, "name": "核心套路篇", "dir": "第1章-核心套路篇", "articles": [
  {"order": 1, "title": "框架思维", "file": "1.1-框架思维.md", "id": "第1章-核心套路篇/1.1-框架思维.md"},
  {"order": 2, "title": "动态规划框架", "file": "1.2-动态规划框架.md", "id": "第1章-核心套路篇/1.2-动态规划框架.md"}]}]}''';

Future<List<Chapter>> loadTestChapters() async => parseIndexJson(testIndexRaw);
