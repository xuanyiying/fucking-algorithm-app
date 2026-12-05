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
  const BookmarksPage({
    super.key,
    required this.store,
    required this.notifier,
    required this.bundle,
  });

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
    if (oldWidget.store != widget.store || oldWidget.bundle != widget.bundle) {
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
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          article: article,
          bundle: widget.bundle,
          store: widget.store,
          notifier: widget.notifier,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final cs = Theme.of(context).colorScheme;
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          '书签与笔记',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          '${marks.length} 个书签 · ${notes.length} 条笔记',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: cs.outline,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        if (marks.isEmpty)
          _EmptyState(colorScheme: cs)
        else
          for (final b in marks)
            if (find(b.articleId) case final article?) ...[
              _BookmarkCard(
                article: article,
                noteCount: notes
                    .where((n) => n.articleId == b.articleId)
                    .length,
                colorScheme: cs,
                onTap: () => _open(context, article),
              ),
              for (final n in notes.where((n) => n.articleId == b.articleId))
                _NoteTile(
                  note: n,
                  colorScheme: cs,
                  onDelete: () async {
                    await widget.store.deleteNote(n.id);
                    widget.notifier.bump();
                  },
                  onTap: () => _open(context, article),
                ),
              const SizedBox(height: 8),
            ],
      ],
    );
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

/// 书签卡片：火橙书签徽标 + 文章标题 + 笔记数
class _BookmarkCard extends StatelessWidget {
  final Article article;
  final int noteCount;
  final ColorScheme colorScheme;
  final VoidCallback onTap;
  const _BookmarkCard({
    required this.article,
    required this.noteCount,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.tertiaryContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.bookmark_rounded,
                  size: 20,
                  color: cs.onTertiaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  article.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
              if (noteCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$noteCount 笔记',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, size: 20, color: cs.outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// 笔记行：左侧引用竖线 + 内容 + 删除
class _NoteTile extends StatelessWidget {
  final Note note;
  final ColorScheme colorScheme;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  const _NoteTile({
    required this.note,
    required this.colorScheme,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 22),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 3,
                height: 34,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  note.content,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.45,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.delete_outline, size: 18, color: cs.outline),
                tooltip: '删除笔记',
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 空状态：墨蓝虚线圈 + 文案
class _EmptyState extends StatelessWidget {
  final ColorScheme colorScheme;
  const _EmptyState({required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final cs = colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.7),
          strokeAlign: BorderSide.strokeAlignInside,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cs.tertiaryContainer.withValues(alpha: 0.5),
            ),
            child: Icon(
              Icons.bookmark_border_rounded,
              size: 30,
              color: cs.tertiary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '还没有书签',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '阅读文章时点击右上角书签即可收藏',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.outline),
          ),
        ],
      ),
    );
  }
}
