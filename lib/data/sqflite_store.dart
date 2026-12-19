import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'library_store.dart';
import 'models.dart';

class SqfliteLibraryStore implements LibraryStore {
  final bool inMemory;
  Database? _db;

  SqfliteLibraryStore({this.inMemory = false});

  @override
  Future<void> init() async {
    final options = OpenDatabaseOptions(
        version: 5, onCreate: _onCreate, onUpgrade: _onUpgrade);
    _db = inMemory
        ? await databaseFactory.openDatabase(inMemoryDatabasePath,
            options: options)
        : await databaseFactory.openDatabase(
            p.join(await databaseFactory.getDatabasesPath(), 'algo_book.db'),
            options: options,
          );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE progress (
        article_id TEXT PRIMARY KEY,
        scroll_ratio REAL NOT NULL,
        is_read INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE bookmarks (
        article_id TEXT PRIMARY KEY,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        article_id TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE checkins (
        date TEXT PRIMARY KEY,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE snippets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        language TEXT NOT NULL DEFAULT '',
        code TEXT NOT NULL,
        source_article_id TEXT,
        is_built_in INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE problem_favorites (
        url TEXT PRIMARY KEY,
        label TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE imported_articles (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        file_name TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
  }

  Future<void> _onUpgrade(Database db, int old, int newV) async {
    if (old < 2) {
      await db.execute('''
        CREATE TABLE checkins (
          date TEXT PRIMARY KEY,
          created_at INTEGER NOT NULL
        )''');
    }
    if (old < 3) {
      await db.execute('''
        CREATE TABLE snippets (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          language TEXT NOT NULL DEFAULT '',
          code TEXT NOT NULL,
          source_article_id TEXT,
          is_built_in INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL
        )''');
    }
    if (old < 4) {
      await db.execute('''
        CREATE TABLE problem_favorites (
          url TEXT PRIMARY KEY,
          label TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
    }
    if (old < 5) {
      await db.execute('''
        CREATE TABLE imported_articles (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          file_name TEXT NOT NULL,
          content TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
    }
  }

  Database get _d => _db!;

  Future<void> close() => _d.close();

  @override
  Future<ReadProgress?> getProgress(String articleId) async {
    if (_db == null) return null;
    final rows = await _d.query('progress',
        where: 'article_id = ?', whereArgs: [articleId], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ReadProgress(r['article_id'] as String, r['scroll_ratio'] as double,
        (r['is_read'] as int) == 1, r['updated_at'] as int);
  }

  @override
  Future<void> saveProgress(
      String articleId, double scrollRatio, bool isRead) async {
    if (_db == null) return;
    await _d.insert(
        'progress',
        {
          'article_id': articleId,
          'scroll_ratio': scrollRatio,
          'is_read': isRead ? 1 : 0,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<ReadProgress?> latestRead() async {
    if (_db == null) return null;
    final rows =
        await _d.query('progress', orderBy: 'updated_at DESC', limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ReadProgress(r['article_id'] as String, r['scroll_ratio'] as double,
        (r['is_read'] as int) == 1, r['updated_at'] as int);
  }

  @override
  Future<bool> isBookmarked(String articleId) async {
    if (_db == null) return false;
    final rows = await _d.query('bookmarks',
        where: 'article_id = ?', whereArgs: [articleId], limit: 1);
    return rows.isNotEmpty;
  }

  @override
  Future<void> toggleBookmark(String articleId) async {
    if (_db == null) return;
    if (await isBookmarked(articleId)) {
      await _d
          .delete('bookmarks', where: 'article_id = ?', whereArgs: [articleId]);
    } else {
      await _d.insert('bookmarks', {
        'article_id': articleId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  @override
  Future<List<Bookmark>> bookmarks() async {
    if (_db == null) return const [];
    final rows = await _d.query('bookmarks', orderBy: 'created_at DESC');
    return rows
        .map((r) => Bookmark(r['article_id'] as String, r['created_at'] as int))
        .toList();
  }

  @override
  Future<List<Note>> notesFor(String articleId) async {
    if (_db == null) return const [];
    final rows = await _d.query('notes',
        where: 'article_id = ?', whereArgs: [articleId], orderBy: 'id DESC');
    return rows
        .map((r) => Note(r['id'] as int, r['article_id'] as String,
            r['content'] as String, r['created_at'] as int))
        .toList();
  }

  @override
  Future<void> addNote(String articleId, String content) async {
    if (_db == null) return;
    await _d.insert('notes', {
      'article_id': articleId,
      'content': content,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> deleteNote(int id) async {
    if (_db == null) return;
    await _d.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> checkin(String date) async {
    if (_db == null) return;
    await _d.insert('checkins', {
      'date': date,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  @override
  Future<bool> isCheckedIn(String date) async {
    if (_db == null) return false;
    final rows =
        await _d.query('checkins', where: 'date = ?', whereArgs: [date], limit: 1);
    return rows.isNotEmpty;
  }

  @override
  Future<Set<String>> checkinsInMonth(int year, int month) async {
    if (_db == null) return const {};
    final prefix = '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final rows = await _d.query('checkins',
        where: 'date LIKE ?', whereArgs: ['$prefix%']);
    return rows.map((r) => r['date'] as String).toSet();
  }

  @override
  Future<int> currentStreak() async {
    if (_db == null) return 0;
    // 只需从今天往前数连续日期，无需加载全部历史，限制查询条数避免大数据量下的性能问题
    // （最长支持约 2 年的连续打卡）
    final rows = await _d.query('checkins', orderBy: 'date DESC', limit: 730);
    final checked = rows.map((r) => r['date'] as String).toSet();
    if (checked.isEmpty) return 0;

    var streak = 0;
    var d = DateTime.now();
    // 如果今天还没打卡，从昨天开始算
    final today = _fmt(d);
    if (!checked.contains(today)) {
      d = d.subtract(const Duration(days: 1));
    }
    while (checked.contains(_fmt(d))) {
      streak++;
      d = d.subtract(const Duration(days: 1));
    }
    return streak;
  }

  @override
  Future<int> totalCheckins() async {
    if (_db == null) return 0;
    final rows = await _d.rawQuery('SELECT COUNT(*) AS c FROM checkins');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  String _fmt(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Future<List<CodeSnippet>> snippets() async {
    if (_db == null) return const [];
    final rows = await _d.query('snippets', orderBy: 'is_built_in DESC, created_at DESC');
    return rows
        .map((r) => CodeSnippet(
              id: r['id'] as int,
              title: r['title'] as String,
              language: r['language'] as String? ?? '',
              code: r['code'] as String,
              sourceArticleId: r['source_article_id'] as String?,
              isBuiltIn: (r['is_built_in'] as int) == 1,
              createdAt: r['created_at'] as int,
            ))
        .toList();
  }

  @override
  Future<int> addSnippet({
    required String title,
    required String language,
    required String code,
    String? sourceArticleId,
    bool isBuiltIn = false,
  }) async {
    if (_db == null) return -1;
    return await _d.insert('snippets', {
      'title': title,
      'language': language,
      'code': code,
      'source_article_id': sourceArticleId,
      'is_built_in': isBuiltIn ? 1 : 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> deleteSnippet(int id) async {
    if (_db == null) return;
    await _d.delete('snippets', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> ensureBuiltInSnippets(List<CodeSnippet> builtIns) async {
    if (_db == null) return;
    // 只插入不存在的内置模板（按 title+code 去重）
    for (final s in builtIns) {
      final existing = await _d.query('snippets',
          where: 'is_built_in = 1 AND title = ? AND code = ?',
          whereArgs: [s.title, s.code],
          limit: 1);
      if (existing.isEmpty) {
        await _d.insert('snippets', {
          'title': s.title,
          'language': s.language,
          'code': s.code,
          'source_article_id': s.sourceArticleId,
          'is_built_in': 1,
          'created_at': s.createdAt,
        });
      }
    }
  }

  @override
  Future<List<ImportedArticle>> importedArticles() async {
    if (_db == null) return const [];
    final rows =
        await _d.query('imported_articles', orderBy: 'created_at DESC');
    return rows
        .map((r) => ImportedArticle(
              id: r['id'] as String,
              title: r['title'] as String,
              fileName: r['file_name'] as String,
              content: r['content'] as String,
              createdAt: r['created_at'] as int,
            ))
        .toList();
  }

  @override
  Future<String?> importedContent(String id) async {
    if (_db == null) return null;
    final rows = await _d.query('imported_articles',
        columns: ['content'], where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['content'] as String;
  }

  @override
  Future<ImportedArticle?> findImportedByFileName(String fileName) async {
    if (_db == null) return null;
    final rows = await _d.query('imported_articles',
        where: 'file_name = ?', whereArgs: [fileName], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ImportedArticle(
      id: r['id'] as String,
      title: r['title'] as String,
      fileName: r['file_name'] as String,
      content: r['content'] as String,
      createdAt: r['created_at'] as int,
    );
  }

  @override
  Future<int> addImportedArticle({
    required String title,
    required String fileName,
    required String content,
  }) async {
    if (_db == null) return -1;
    final now = DateTime.now().millisecondsSinceEpoch;
    return await _d.insert('imported_articles', {
      'id': '$importedArticleIdPrefix${now}_${fileName.hashCode}',
      'title': title,
      'file_name': fileName,
      'content': content,
      'created_at': now,
    });
  }

  @override
  Future<void> deleteImportedArticle(String id) async {
    if (_db == null) return;
    final batch = _d.batch();
    batch.delete('imported_articles', where: 'id = ?', whereArgs: [id]);
    batch.delete('progress', where: 'article_id = ?', whereArgs: [id]);
    batch.delete('bookmarks', where: 'article_id = ?', whereArgs: [id]);
    batch.delete('notes', where: 'article_id = ?', whereArgs: [id]);
    await batch.commit(noResult: true);
  }

  @override
  Future<List<LeetCodeFavorite>> problemFavorites() async {
    if (_db == null) return const [];
    final rows = await _d.query('problem_favorites', orderBy: 'created_at DESC');
    return rows
        .map((r) => LeetCodeFavorite(
              url: r['url'] as String,
              label: r['label'] as String,
              createdAt: r['created_at'] as int,
            ))
        .toList();
  }

  @override
  Future<bool> isProblemFavorited(String url) async {
    if (_db == null) return false;
    final rows = await _d.query('problem_favorites',
        where: 'url = ?', whereArgs: [url], limit: 1);
    return rows.isNotEmpty;
  }

  @override
  Future<void> toggleProblemFavorite({
    required String url,
    required String label,
  }) async {
    if (_db == null) return;
    final rows = await _d.query('problem_favorites',
        where: 'url = ?', whereArgs: [url], limit: 1);
    if (rows.isNotEmpty) {
      await _d.delete('problem_favorites', where: 'url = ?', whereArgs: [url]);
    } else {
      await _d.insert('problem_favorites', {
        'url': url,
        'label': label,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }
}
