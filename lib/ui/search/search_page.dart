import 'package:flutter/material.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';
import '../leetcode/problem_favorites_page.dart';
import '../leetcode/problem_list.dart';
import '../reader/reader_page.dart';

/// 搜索范围：站内文章全文 / 算法题索引
enum _SearchScope { articles, problems }

class _SearchHit {
  final Article article;
  final bool titleMatch;
  final String? snippet; // 正文片段（仅正文匹配时有）
  final int matchCount; // 正文匹配次数

  const _SearchHit({
    required this.article,
    required this.titleMatch,
    this.snippet,
    this.matchCount = 0,
  });
}

class SearchPage extends StatefulWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const SearchPage({super.key, required this.bundle, required this.store, required this.notifier});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  List<Chapter> _chapters = const [];
  List<ImportedArticle> _imported = const [];
  List<_SearchHit> _hits = const [];
  bool _searching = false;
  var _scope = _SearchScope.articles;
  final List<String> _history = [];
  static const _maxHistory = 10;

  @override
  void initState() {
    super.initState();
    _loadChapters();
    // 自动聚焦
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  Future<void> _loadChapters() async {
    final results = await Future.wait([
      loadChapters(bundle: widget.bundle),
      widget.store.importedArticles(),
    ]);
    if (!mounted) return;
    setState(() {
      _chapters = results[0] as List<Chapter>;
      _imported = results[1] as List<ImportedArticle>;
    });
  }

  Future<void> _search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _hits = const [];
        _searching = false;
      });
      return;
    }

    setState(() => _searching = true);

    final hits = <_SearchHit>[];
    final lowerQ = q.toLowerCase();

    for (final chapter in _chapters) {
      for (final article in chapter.articles) {
        final titleLower = article.title.toLowerCase();
        final titleMatch = titleLower.contains(lowerQ);

        // 快速路径：只有标题匹配的话不用加载正文
        if (titleMatch) {
          hits.add(_SearchHit(
            article: article,
            titleMatch: true,
          ));
          continue;
        }

        // 正文匹配：加载 md
        try {
          final md = await loadArticleMd(article.id, bundle: widget.bundle);
          final mdLower = md.toLowerCase();
          final count = _countOccurrences(mdLower, lowerQ);
          if (count > 0) {
            final snippet = _extractSnippet(md, q);
            hits.add(_SearchHit(
              article: article,
              titleMatch: false,
              snippet: snippet,
              matchCount: count,
            ));
          }
        } catch (_) {
          // 忽略加载失败
        }
      }
    }

    // 导入的文章同样参与标题与正文搜索
    for (final imported in _imported) {
      final article = Article(0, imported.title, imported.id);
      final titleMatch = imported.title.toLowerCase().contains(lowerQ);
      if (titleMatch) {
        hits.add(_SearchHit(article: article, titleMatch: true));
        continue;
      }
      final mdLower = imported.content.toLowerCase();
      final count = _countOccurrences(mdLower, lowerQ);
      if (count > 0) {
        hits.add(_SearchHit(
          article: article,
          titleMatch: false,
          snippet: _extractSnippet(imported.content, q),
          matchCount: count,
        ));
      }
    }

    // 排序：标题匹配在前，正文匹配多的在前
    hits.sort((a, b) {
      if (a.titleMatch != b.titleMatch) {
        return a.titleMatch ? -1 : 1;
      }
      return b.matchCount.compareTo(a.matchCount);
    });

    if (!mounted) return;
    setState(() {
      _hits = hits;
      _searching = false;
    });
  }

  int _countOccurrences(String text, String query) {
    if (query.isEmpty) return 0;
    var count = 0;
    var start = 0;
    while (true) {
      final index = text.indexOf(query, start);
      if (index == -1) break;
      count++;
      start = index + query.length;
    }
    return count;
  }

  String _extractSnippet(String text, String query) {
    final lowerText = text.toLowerCase();
    final lowerQ = query.toLowerCase();
    final index = lowerText.indexOf(lowerQ);
    if (index == -1) return text.length > 100 ? text.substring(0, 100) : text;

    const window = 40;
    final start = (index - window).clamp(0, text.length - 1);
    final end = (index + query.length + window).clamp(1, text.length);
    var snippet = text.substring(start, end).replaceAll('\n', ' ');
    // 清理 markdown 标记，只保留纯文本片段
    snippet = snippet
        .replaceAll(RegExp(r'[#*`>_~\-]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final prefix = start > 0 ? '…' : '';
    final suffix = end < text.length ? '…' : '';
    return '$prefix$snippet$suffix';
  }

  void _submitSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    setState(() {
      _history.remove(q);
      _history.insert(0, q);
      if (_history.length > _maxHistory) _history.removeLast();
    });
    _search(q);
  }

  void _switchScope(_SearchScope next) {
    if (_scope == next) return;
    setState(() => _scope = next);
    // 切回文章范围时按当前关键词重新搜索
    if (next == _SearchScope.articles) _search(_controller.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final query = _controller.text.trim();
    final inArticles = _scope == _SearchScope.articles;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: TextField(
          controller: _controller,
          focusNode: _focusNode,
          autofocus: true,
          decoration: InputDecoration(
            hintText: inArticles ? '搜索标题或正文…' : '搜索题号、题目名称或文章…',
            border: InputBorder.none,
            hintStyle: TextStyle(color: colorScheme.outline),
            suffixIcon: query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 20),
                    onPressed: () {
                      _controller.clear();
                      if (inArticles) {
                        _search('');
                      } else {
                        setState(() {});
                      }
                      _focusNode.requestFocus();
                    },
                  )
                : null,
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (v) {
            if (inArticles) _submitSearch(v);
          },
          onChanged: (v) {
            if (!inArticles) {
              // 题目列表随关键词即时过滤
              setState(() {});
              return;
            }
            if (v.trim().isEmpty) {
              _search('');
            }
          },
        ),
        actions: [
          if (!inArticles)
            IconButton(
              icon: const Icon(Icons.favorite),
              tooltip: '我的收藏',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ProblemFavoritesPage(
                  store: widget.store,
                  notifier: widget.notifier,
                ),
              )),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                _ScopeChip(
                  label: '文章',
                  selected: inArticles,
                  onTap: () => _switchScope(_SearchScope.articles),
                ),
                const SizedBox(width: 8),
                _ScopeChip(
                  label: '算法题',
                  selected: !inArticles,
                  onTap: () => _switchScope(_SearchScope.problems),
                ),
              ],
            ),
          ),
        ),
      ),
      body: inArticles
          ? _buildBody(colorScheme, query)
          : ProblemList(
              query: query,
              bundle: widget.bundle,
              store: widget.store,
              notifier: widget.notifier,
            ),
    );
  }

  Widget _buildBody(ColorScheme colorScheme, String query) {
    if (_searching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (query.isEmpty) {
      // 搜索历史
      if (_history.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search, size: 64, color: colorScheme.outlineVariant),
              const SizedBox(height: 16),
              Text('输入关键词搜索算法文章',
                  style: TextStyle(color: colorScheme.outline)),
            ],
          ),
        );
      }
      return _buildHistory(colorScheme);
    }

    if (_hits.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 64, color: colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text('没有找到 "$query"',
                style: TextStyle(color: colorScheme.outline)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _hits.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final hit = _hits[index];
        return _HitTile(
          hit: hit,
          query: query,
          bundle: widget.bundle,
          store: widget.store,
          notifier: widget.notifier,
        );
      },
    );
  }

  Widget _buildHistory(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: [
              Text('搜索历史',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                      )),
              const Spacer(),
              if (_history.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _history.clear()),
                  child: Text('清空',
                      style: TextStyle(color: colorScheme.outline)),
                ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in _history)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ActionChip(
                  avatar: const Icon(Icons.history, size: 16),
                  label: Text(h),
                  onPressed: () {
                    _controller.text = h;
                    _search(h);
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HitTile extends StatelessWidget {
  final _SearchHit hit;
  final String query;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const _HitTile({
    required this.hit,
    required this.query,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: hit.titleMatch
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          hit.titleMatch ? Icons.title : Icons.text_fields,
          size: 18,
          color: hit.titleMatch
              ? colorScheme.onPrimary
              : colorScheme.onSurfaceVariant,
        ),
      ),
      title: _highlight(hit.article.title, query, colorScheme),
      subtitle: hit.snippet != null
          ? Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _highlight(hit.snippet!, query, colorScheme,
                  isSnippet: true),
            )
          : null,
      trailing: hit.matchCount > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('${hit.matchCount}',
                  style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600)),
            )
          : null,
      onTap: () {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => ReaderPage(
                article: hit.article, bundle: bundle, store: store, notifier: notifier)));
      },
    );
  }

  Widget _highlight(String text, String query, ColorScheme colorScheme,
      {bool isSnippet = false}) {
    if (query.isEmpty) {
      return Text(text,
          style: TextStyle(
            fontWeight: hit.titleMatch || !isSnippet ? FontWeight.w500 : null,
            color: isSnippet ? colorScheme.outline : null,
          ));
    }
    final lowerText = text.toLowerCase();
    final lowerQ = query.toLowerCase();
    final matches = <int>[];
    var start = 0;
    while (true) {
      final index = lowerText.indexOf(lowerQ, start);
      if (index == -1) break;
      matches.add(index);
      start = index + lowerQ.length;
    }

    if (matches.isEmpty) {
      return Text(text,
          style: TextStyle(
            fontWeight: hit.titleMatch || !isSnippet ? FontWeight.w500 : null,
            color: isSnippet ? colorScheme.outline : null,
          ));
    }

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final m in matches) {
      if (m > cursor) {
        spans.add(TextSpan(
          text: text.substring(cursor, m),
          style: TextStyle(
            fontWeight: hit.titleMatch || !isSnippet ? FontWeight.w500 : null,
            color: isSnippet ? colorScheme.outline : null,
          ),
        ));
      }
      spans.add(TextSpan(
        text: text.substring(m, m + query.length),
        style: TextStyle(
          backgroundColor: colorScheme.primary.withValues(alpha: 0.25),
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ));
      cursor = m + query.length;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(
        text: text.substring(cursor),
        style: TextStyle(
          fontWeight: hit.titleMatch || !isSnippet ? FontWeight.w500 : null,
          color: isSnippet ? colorScheme.outline : null,
        ),
      ));
    }

    return RichText(text: TextSpan(children: spans));
  }
}

/// 搜索范围切换：沿用应用内筛选芯片的样式
class _ScopeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colorScheme.primary
          : colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
