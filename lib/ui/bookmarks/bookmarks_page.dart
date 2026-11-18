import 'package:flutter/material.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';
import '../reader/reader_page.dart';

class BookmarksPage extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  final AssetBundle bundle;
  const BookmarksPage(
      {super.key,
      required this.store,
      required this.notifier,
      required this.bundle});

  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  List<dynamic>? _data;

  @override
  void initState() {
    super.initState();
    widget.notifier.addListener(_refresh);
    _load();
  }

  @override
  void didUpdateWidget(covariant BookmarksPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notifier != widget.notifier) {
      oldWidget.notifier.removeListener(_refresh);
      widget.notifier.addListener(_refresh);
    }
    if (oldWidget.store != widget.store ||
        oldWidget.bundle != widget.bundle) {
      _load();
    }
  }

  @override
  void dispose() {
    widget.notifier.removeListener(_refresh);
    super.dispose();
  }

  // notifier 变化（书签/笔记更新）时刷新数据；
  // 普通重建不再触发数据库查询
  void _refresh() => _load();

  Future<void> _load() async {
    final data = await _loadAll();
    if (mounted) setState(() => _data = data);
  }

  void _open(BuildContext context, Article article) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
            article: article,
            bundle: widget.bundle,
            store: widget.store,
            notifier: widget.notifier)));
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final chapters = data[0] as List<Chapter>;
    final marks = data[1] as List<Bookmark>;
    final notes = data[2] as List<Note>;
    Article? find(String id) {
      for (final c in chapters) {
        for (final a in c.articles) {
          if (a.id == id) return a;
        }
      }
      return null;
    }

    return ListView(children: [
      const Padding(
          padding: EdgeInsets.all(16),
          child: Text('书签与笔记',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
      if (marks.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('暂无书签')),
      for (final b in marks)
        if (find(b.articleId) case final article?) ...[
          ListTile(
            leading: const Icon(Icons.bookmark, size: 20),
            title: Text(article.title),
            onTap: () => _open(context, article),
          ),
          for (final n in notes.where((n) => n.articleId == b.articleId))
            ListTile(
              title: Text(n.content),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  await widget.store.deleteNote(n.id);
                  widget.notifier.bump();
                },
              ),
              onTap: () => _open(context, article),
            ),
        ],
    ]);
  }

  Future<List<dynamic>> _loadAll() => Future.wait([
        loadChapters(bundle: widget.bundle),
        widget.store.bookmarks(),
        () async {
          final marks = await widget.store.bookmarks();
          final all = <Note>[];
          for (final b in marks) {
            all.addAll(await widget.store.notesFor(b.articleId));
          }
          return all;
        }(),
      ]);
}
