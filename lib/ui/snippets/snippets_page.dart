import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../content/built_in_snippets.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';

class SnippetsPage extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  const SnippetsPage({super.key, required this.store, required this.notifier});

  @override
  State<SnippetsPage> createState() => _SnippetsPageState();
}

class _SnippetsPageState extends State<SnippetsPage> {
  List<CodeSnippet> _all = const [];
  final _searchController = TextEditingController();
  String _query = '';
  int _filter = 0; // 0:全部 1:内置 2:自定义

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await widget.store.ensureBuiltInSnippets(builtInSnippets());
    await _load();
  }

  Future<void> _load() async {
    final all = await widget.store.snippets();
    if (!mounted) return;
    setState(() => _all = all);
  }

  List<CodeSnippet> get _filtered {
    var list = _all;
    if (_filter == 1) list = list.where((s) => s.isBuiltIn).toList();
    if (_filter == 2) list = list.where((s) => !s.isBuiltIn).toList();
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list.where((s) {
        return s.title.toLowerCase().contains(q) ||
            s.code.toLowerCase().contains(q) ||
            s.language.toLowerCase().contains(q);
      }).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.notifier,
        builder: (_, _) {
          _load();
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                title: const Text('算法模板'),
                floating: true,
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(72),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: '搜索模板…',
                            isDense: true,
                            prefixIcon: const Icon(Icons.search, size: 20),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Row(
                          children: [
                            _FilterChip(
                              label: '全部 (${_all.length})',
                              selected: _filter == 0,
                              onTap: () => setState(() => _filter = 0),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: '内置 (${_all.where((s) => s.isBuiltIn).length})',
                              selected: _filter == 1,
                              onTap: () => setState(() => _filter = 1),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: '自定义 (${_all.where((s) => !s.isBuiltIn).length})',
                              selected: _filter == 2,
                              onTap: () => setState(() => _filter = 2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_all.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.code,
                            size: 48, color: colorScheme.outlineVariant),
                        const SizedBox(height: 12),
                        Text('暂无模板',
                            style: TextStyle(color: colorScheme.outline)),
                        const SizedBox(height: 4),
                        Text('阅读文章时长按代码块即可收藏',
                            style: TextStyle(
                                color: colorScheme.outline, fontSize: 12)),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        _SnippetTile(snippet: _filtered[index], store: widget.store, notifier: widget.notifier),
                    childCount: _filtered.length,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
            )),
      ),
    );
  }
}

class _SnippetTile extends StatelessWidget {
  final CodeSnippet snippet;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const _SnippetTile({required this.snippet, required this.store, required this.notifier});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final preview = snippet.code.length > 120
        ? '${snippet.code.substring(0, 120)}…'
        : snippet.code;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showDetail(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Row(
                children: [
                  Icon(
                    snippet.isBuiltIn ? Icons.auto_awesome : Icons.bookmark,
                    size: 16,
                    color: snippet.isBuiltIn
                        ? colorScheme.tertiary
                        : colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(snippet.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      snippet.language.isEmpty ? 'code' : snippet.language,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              child: Text(preview,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        color: colorScheme.onSurfaceVariant,
                      )),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDetail(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(snippet.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            )),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy),
                    tooltip: '复制代码',
                    onPressed: () async {
                      await Clipboard.setData(
                          ClipboardData(text: snippet.code));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已复制到剪贴板')),
                        );
                      }
                    },
                  ),
                  if (!snippet.isBuiltIn)
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: '删除',
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('删除模板'),
                            content: Text('确定删除 "${snippet.title}" 吗？'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(false),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(context).pop(true),
                                child: const Text('删除'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && context.mounted) {
                          await store.deleteSnippet(snippet.id);
                          notifier.bump();
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      },
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                children: [
                  Icon(
                    snippet.isBuiltIn ? Icons.auto_awesome : Icons.bookmark,
                    size: 14,
                    color: snippet.isBuiltIn
                        ? colorScheme.tertiary
                        : colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    snippet.isBuiltIn ? '内置模板' : '自定义收藏',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colorScheme.outline,
                        ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      snippet.language.isEmpty ? 'code' : snippet.language,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    snippet.code,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontFamily: 'monospace',
                          height: 1.5,
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
