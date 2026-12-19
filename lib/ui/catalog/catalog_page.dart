import 'package:flutter/material.dart';

import '../../content/article_index.dart';
import '../../content/import_service.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';
import '../page_header.dart';
import '../reader/reader_page.dart';
import '../theme.dart';

class _CatalogData {
  final List<Chapter> chapters;
  final List<ImportedArticle> imported;
  final ReadProgress? latest;
  final Map<String, bool> read;
  final Map<String, bool> marked;
  const _CatalogData(
      this.chapters, this.imported, this.latest, this.read, this.marked);
}

class CatalogPage extends StatefulWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const CatalogPage({
    super.key,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  _CatalogData? _data;

  @override
  void initState() {
    super.initState();
    widget.notifier.addListener(_refresh);
    _load();
  }

  @override
  void didUpdateWidget(covariant CatalogPage oldWidget) {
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

  // notifier 变化（阅读进度/书签更新）时刷新数据；
  // 普通重建不再触发数据库查询
  void _refresh() => _load();

  Future<void> _load() async {
    final data = await _loadData();
    if (mounted) setState(() => _data = data);
  }

  Future<_CatalogData> _loadData() async {
    final chapters = await loadChapters(bundle: widget.bundle);
    final imported = await widget.store.importedArticles();
    final latest = await widget.store.latestRead();
    final read = <String, bool>{};
    final marked = <String, bool>{};
    for (final c in chapters) {
      for (final a in c.articles) {
        final p = await widget.store.getProgress(a.id);
        read[a.id] = p?.isRead ?? false;
        marked[a.id] = await widget.store.isBookmarked(a.id);
      }
    }
    for (final a in imported) {
      final p = await widget.store.getProgress(a.id);
      read[a.id] = p?.isRead ?? false;
      marked[a.id] = await widget.store.isBookmarked(a.id);
    }
    return _CatalogData(chapters, imported, latest, read, marked);
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final totalArticles = data.chapters.fold<int>(
      0,
      (sum, c) => sum + c.articles.length,
    );
    final readCount = data.read.values.where((v) => v).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        PageHeader(
          title: '目录',
          meta: '${data.chapters.length} 章 · $totalArticles 篇'
              '${data.imported.isEmpty ? '' : ' · 导入 ${data.imported.length} 篇'}'
              ' · 已读 $readCount',
        ),
        if (data.latest != null)
          _ContinueCard(
            latest: data.latest!,
            chapters: data.chapters,
            imported: data.imported,
            bundle: widget.bundle,
            store: widget.store,
            notifier: widget.notifier,
          ),
        _ImportedSection(
          imported: data.imported,
          read: data.read,
          marked: data.marked,
          bundle: widget.bundle,
          store: widget.store,
          notifier: widget.notifier,
        ),
        // 目录树：章节节点原地展开/收起，不做页面跳转
        for (final c in data.chapters)
          _ChapterCard(
            chapter: c,
            data: data,
            bundle: widget.bundle,
            store: widget.store,
            notifier: widget.notifier,
          ),
      ],
    );
  }
}

/// 章节卡片：头部为章节徽标 + 阅读进度，点击原地展开文章列表
class _ChapterCard extends StatelessWidget {
  final Chapter chapter;
  final _CatalogData data;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const _ChapterCard({
    required this.chapter,
    required this.data,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = chapter.articles.length;
    final readCount = chapter.articles
        .where((a) => data.read[a.id] == true)
        .length;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        collapsedShape: const Border(),
        shape: const Border(),
        leading: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${chapter.number}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontFamily: 'monospace',
              color: cs.onPrimaryContainer,
            ),
          ),
        ),
        title: Text(
          chapter.name,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4, right: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$total 篇 · 已读 $readCount',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: cs.outline,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : readCount / total,
                  minHeight: 4,
                  backgroundColor: cs.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation(cs.primary),
                ),
              ),
            ],
          ),
        ),
        childrenPadding: const EdgeInsets.only(bottom: 6, top: 2),
        children: [
          for (var i = 0; i < chapter.articles.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                color: cs.outlineVariant.withValues(alpha: 0.4),
              ),
            _ArticleTile(
              chapter: chapter,
              article: chapter.articles[i],
              isRead: data.read[chapter.articles[i].id] == true,
              isMarked: data.marked[chapter.articles[i].id] == true,
              bundle: bundle,
              store: store,
              notifier: notifier,
            ),
          ],
        ],
      ),
    );
  }
}

/// 文章行：编号 + 标题（已读置灰）+ 书签角标
class _ArticleTile extends StatelessWidget {
  final Chapter chapter;
  final Article article;
  final bool isRead;
  final bool isMarked;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const _ArticleTile({
    required this.chapter,
    required this.article,
    required this.isRead,
    required this.isMarked,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReaderPage(
            article: article,
            bundle: bundle,
            store: store,
            notifier: notifier,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Text(
              '${chapter.number}.${article.order}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isRead ? cs.primary : cs.outline,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                article.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isRead
                      ? cs.onSurface.withValues(alpha: 0.55)
                      : cs.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isRead) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle, size: 16, color: cs.primary),
            ],
            if (isMarked) ...[
              const SizedBox(width: 8),
              // 与书签页的火橙徽标保持同一语义色
              Icon(Icons.bookmark, size: 16, color: cs.tertiary),
            ],
          ],
        ),
      ),
    );
  }
}

/// 我的导入：导入本地 Markdown 文件，列出已导入文章并支持删除。
class _ImportedSection extends StatelessWidget {
  final List<ImportedArticle> imported;
  final Map<String, bool> read;
  final Map<String, bool> marked;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const _ImportedSection({
    required this.imported,
    required this.read,
    required this.marked,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  Future<void> _import(BuildContext context) async {
    try {
      final result = await ImportService(store).pickAndImport();
      if (!context.mounted) return;
      notifier.bump();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：$e')),
      );
    }
  }

  Future<void> _delete(BuildContext context, ImportedArticle article) async {
    await store.deleteImportedArticle(article.id);
    if (!context.mounted) return;
    notifier.bump();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已删除「${article.title}」')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.import_contacts_rounded,
                  size: 22,
                  color: cs.onSecondaryContainer,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '我的导入',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      imported.isEmpty ? '暂无导入文章' : '${imported.length} 篇',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: cs.outline,
                          ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '导入 Markdown 文件',
                icon: const Icon(Icons.file_upload_outlined),
                onPressed: () => _import(context),
              ),
              const SizedBox(width: 4),
            ],
          ),
          if (imported.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                '点击右上角导入本地 .md 文件，即可像内置章节一样阅读、做笔记。',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: cs.outline,
                    ),
              ),
            )
          else
            for (var i = 0; i < imported.length; i++) ...[
              Divider(
                height: 1,
                indent: 16,
                color: cs.outlineVariant.withValues(alpha: 0.4),
              ),
              _ImportedTile(
                article: imported[i],
                isRead: read[imported[i].id] == true,
                isMarked: marked[imported[i].id] == true,
                bundle: bundle,
                store: store,
                notifier: notifier,
                onDelete: () => _delete(context, imported[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _ImportedTile extends StatelessWidget {
  final ImportedArticle article;
  final bool isRead;
  final bool isMarked;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  final VoidCallback onDelete;
  const _ImportedTile({
    required this.article,
    required this.isRead,
    required this.isMarked,
    required this.bundle,
    required this.store,
    required this.notifier,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReaderPage(
            article: Article(0, article.title, article.id),
            bundle: bundle,
            store: store,
            notifier: notifier,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isRead
                              ? cs.onSurface.withValues(alpha: 0.55)
                              : cs.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    article.fileName,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: cs.outline,
                        ),
                  ),
                ],
              ),
            ),
            if (isRead) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle, size: 16, color: cs.primary),
            ],
            if (isMarked) ...[
              const SizedBox(width: 8),
              Icon(Icons.bookmark, size: 16, color: cs.tertiary),
            ],
            const SizedBox(width: 4),
            IconButton(
              tooltip: '删除导入',
              icon: Icon(Icons.delete_outline, size: 20, color: cs.outline),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('删除导入文章'),
                        content: Text('确定删除「${article.title}」吗？相关笔记和书签也会一并删除。'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('取消'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('删除'),
                          ),
                        ],
                      ),
                    );
                if (confirmed == true) onDelete();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final ReadProgress latest;
  final List<Chapter> chapters;
  final List<ImportedArticle> imported;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const _ContinueCard({
    required this.latest,
    required this.chapters,
    required this.imported,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  Article? _find() {
    for (final c in chapters) {
      for (final a in c.articles) {
        if (a.id == latest.articleId) return a;
      }
    }
    for (final a in imported) {
      if (a.id == latest.articleId) {
        return Article(0, a.title, a.id);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final article = _find();
    if (article == null) return const SizedBox.shrink();
    final ratio = (latest.scrollRatio * 100).toStringAsFixed(0);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppInk.ink.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppInk.ink, AppInk.inkDeep],
            ),
          ),
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ReaderPage(
                  article: article,
                  bundle: bundle,
                  store: store,
                  notifier: notifier,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '继续阅读',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 22,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: latest.scrollRatio.clamp(0.0, 1.0),
                            minHeight: 5,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.18,
                            ),
                            valueColor: const AlwaysStoppedAnimation(
                              AppInk.nightFire,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$ratio%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
