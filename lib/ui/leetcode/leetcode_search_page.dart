import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../content/article_index.dart';
import '../../content/leetcode_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../reader/reader_page.dart';
import 'problem_favorites_page.dart';

class LeetCodeSearchPage extends StatefulWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const LeetCodeSearchPage({
    super.key,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  @override
  State<LeetCodeSearchPage> createState() => _LeetCodeSearchPageState();
}

class _LeetCodeSearchPageState extends State<LeetCodeSearchPage> {
  List<LeetCodeIndex> _index = const [];
  List<LeetCodeIndex> _filtered = const [];
  bool _loading = true;
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _build();
  }

  Future<void> _build() async {
    final index = await LeetCodeIndex.build(bundle: widget.bundle);
    if (!mounted) return;
    setState(() {
      _index = index;
      _filtered = index;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('算法题搜索'),
        actions: [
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
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: '搜索题号、题目名称或文章…',
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _controller.clear();
                          _update('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
              onChanged: _update,
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _filtered.isEmpty
              ? _buildEmpty(colorScheme)
              : _buildList(colorScheme),
    );
  }

  void _update(String query) {
    setState(() {
      _filtered = LeetCodeIndex.search(_index, query);
    });
  }

  Widget _buildEmpty(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off,
              size: 48, color: colorScheme.outlineVariant),
          const SizedBox(height: 12),
          Text('没有找到匹配的题目',
              style: TextStyle(color: colorScheme.outline)),
        ],
      ),
    );
  }

  Widget _buildList(ColorScheme colorScheme) {
    final groups = <Chapter, List<LeetCodeIndex>>{};
    for (final item in _filtered) {
      groups.putIfAbsent(item.chapter, () => []).add(item);
    }
    final sortedKeys = groups.keys.toList()
      ..sort((a, b) => a.number.compareTo(b.number));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: sortedKeys.length,
      itemBuilder: (context, idx) {
        final chapter = sortedKeys[idx];
        final items = groups[chapter]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text('第${chapter.number}章 ${chapter.name}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      )),
            ),
            for (final item in items) _ProblemTile(
              item: item,
              bundle: widget.bundle,
              store: widget.store,
              notifier: widget.notifier,
            ),
          ],
        );
      },
    );
  }
}

class _ProblemTile extends StatefulWidget {
  final LeetCodeIndex item;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;

  const _ProblemTile({
    required this.item,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  @override
  State<_ProblemTile> createState() => _ProblemTileState();
}

class _ProblemTileState extends State<_ProblemTile> {
  bool _favorited = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final fav = await widget.store.isProblemFavorited(widget.item.problem.url);
    if (mounted) setState(() => _favorited = fav);
  }

  Future<void> _toggle() async {
    await widget.store.toggleProblemFavorite(
      url: widget.item.problem.url,
      label: widget.item.problem.label,
    );
    widget.notifier.bump();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final prob = widget.item.problem;
    final article = widget.item.article;

    final numMatch = RegExp(r'^(\d+)').firstMatch(prob.label.trim());
    final num = numMatch?.group(1) ?? '';
    final name = numMatch != null
        ? prob.label.substring(numMatch.end).replaceFirst('.', '').trim()
        : prob.label;

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(num.isEmpty ? '?' : num,
            style: TextStyle(
              fontSize: num.length > 3 ? 11 : 13,
              fontWeight: FontWeight.w700,
              color: colorScheme.onPrimaryContainer,
            )),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        article.title,
        style: TextStyle(fontSize: 12, color: colorScheme.outline),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
              _favorited ? Icons.favorite : Icons.favorite_border,
              size: 20,
              color: _favorited ? colorScheme.tertiary : null,
            ),
            tooltip: _favorited ? '取消收藏' : '收藏题目',
            onPressed: _toggle,
          ),
          IconButton(
            icon: const Icon(Icons.open_in_new, size: 20),
            tooltip: '打开 LeetCode',
            onPressed: () => launchUrl(Uri.parse(prob.url),
                mode: LaunchMode.externalApplication),
          ),
          IconButton(
            icon: const Icon(Icons.menu_book_outlined, size: 20),
            tooltip: '阅读对应文章',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ReaderPage(
                article: article,
                bundle: widget.bundle,
                store: widget.store,
                notifier: widget.notifier,
              ),
            )),
          ),
        ],
      ),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
          article: article,
          bundle: widget.bundle,
          store: widget.store,
          notifier: widget.notifier,
        ),
      )),
    );
  }
}
