import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/themes/a11y-light.dart';
import 'package:markdown_widget/markdown_widget.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../content/article_index.dart';
import '../../content/built_in_snippets.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';

/// 支持的代码语言过滤选项
enum CodeLangFilter {
  all('全部'),
  java('Java'),
  python('Python'),
  go('Go'),
  typescript('TypeScript');

  final String label;
  const CodeLangFilter(this.label);

  /// Markdown 围栏标记到过滤枚举的映射
  static CodeLangFilter fromFence(String fenceLabel) {
    final lower = fenceLabel.toLowerCase().trim();
    switch (lower) {
      case 'java':
        return CodeLangFilter.java;
      case 'python':
      case 'py':
        return CodeLangFilter.python;
      case 'go':
      case 'golang':
        return CodeLangFilter.go;
      case 'typescript':
      case 'ts':
        return CodeLangFilter.typescript;
      default:
        return CodeLangFilter.all; // cpp/c/js/无标记 等都归入 all（不单独过滤）
    }
  }

  /// 判断某个 fence language 标签在当前 filter 下是否可见
  bool acceptsFence(String fenceLabel) {
    if (this == CodeLangFilter.all) return true;
    final fence = fromFence(fenceLabel);
    // 非 Java/Go/TS/Python 的代码块（数学示例、伪代码等）不参与语言过滤，始终显示
    return fence == this || fence == CodeLangFilter.all;
  }
}

class ReaderPage extends StatefulWidget {
  final Article article;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const ReaderPage(
      {super.key,
      required this.article,
      required this.bundle,
      required this.store,
      required this.notifier});

  @override
  State<ReaderPage> createState() => ReaderPageState();
}

class ReaderPageState extends State<ReaderPage> {
  late MarkdownGenerator _generator;
  List<Widget> _content = const [];

  final _controller = ScrollController();
  ReadProgress? _restoring;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isRead = false;
  bool _bookmarked = false;
  List<LeetCodeProblem> _problems = const [];

  /// 原始 Markdown（未过滤）
  String _rawMd = '';

  /// 当前语言过滤，默认全部显示
  CodeLangFilter _langFilter = CodeLangFilter.all;

  /// 标题锚点：内容 widget 索引 -> GlobalKey
  final _headingKeys = <int, GlobalKey>{};
  List<TocEntry> _tocRoot = const [];

  @visibleForTesting
  ScrollController get scrollControllerForTest => _controller;

  MarkdownConfig get _config => MarkdownConfig(configs: [
        PreConfig(
          theme: a11yLightTheme,
          wrapper: (child, code, language) {
            return _CodeBlockWrapper(
              code: code,
              language: language,
              sourceArticleId: widget.article.id,
              store: widget.store,
              notifier: widget.notifier,
              child: child,
            );
          },
        ),
        LinkConfig(
            onTap: (url) =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)),
      ]);

  @override
  void initState() {
    super.initState();
    _generator = MarkdownGenerator();
    widget.store.ensureBuiltInSnippets(builtInSnippets());
    _load();
  }

  Future<void> _load() async {
    final md = await loadArticleMd(widget.article.id, bundle: widget.bundle);
    final saved = await widget.store.getProgress(widget.article.id);
    final bookmarked = await widget.store.isBookmarked(widget.article.id);
    if (!mounted) return;

    _rawMd = md;
    _problems = extractLeetCodeLinks(md);
    _restoring = saved;
    _isRead = saved?.isRead ?? false;
    _bookmarked = bookmarked;

    _rebuildContent();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final max = _controller.position.maxScrollExtent;
      final ratio = _restoring?.scrollRatio ?? 0;
      if (ratio > 0 && max > 0) {
        _controller.jumpTo((ratio * max).clamp(0, max));
      }
      _controller.addListener(_onScroll);
    });
  }

  /// 根据当前 `_langFilter` 过滤 Markdown：不匹配的代码块替换为占位提示
  String _applyLangFilter(String md) {
    if (_langFilter == CodeLangFilter.all) return md;
    final buffer = StringBuffer();
    final lines = md.split('\n');
    var i = 0;
    while (i < lines.length) {
      final line = lines[i];
      final fenceMatch = RegExp(r'^```(\S*)').firstMatch(line);
      if (fenceMatch != null) {
        final fenceLabel = fenceMatch.group(1) ?? '';
        final visible = _langFilter.acceptsFence(fenceLabel);
        if (visible) {
          buffer.writeln(line);
          i++;
          // 原样复制直到配对的 ``` 结束
          while (i < lines.length && !RegExp(r'^```\s*$').hasMatch(lines[i])) {
            buffer.writeln(lines[i]);
            i++;
          }
          if (i < lines.length) {
            buffer.writeln(lines[i]); // 闭合 ```
            i++;
          }
        } else {
          // 替换为占位：跳过代码块，插入提示文本
          final targetLang = CodeLangFilter.fromFence(fenceLabel);
          buffer.writeln(
              '> **（已隐藏代码块）** 当前选择「${_langFilter.label}」，此段为 ${_readableLangName(targetLang)} 实现。'
              '点击右上角语言切换可查看。\n');
          i++;
          // 跳过原代码块直到配对的 ```
          while (i < lines.length && !RegExp(r'^```\s*$').hasMatch(lines[i])) {
            i++;
          }
          if (i < lines.length) i++; // 跳过闭合 ```
        }
      } else {
        buffer.writeln(line);
        i++;
      }
    }
    return buffer.toString();
  }

  static String _readableLangName(CodeLangFilter filter) {
    switch (filter) {
      case CodeLangFilter.java:
        return 'Java';
      case CodeLangFilter.python:
        return 'Python';
      case CodeLangFilter.go:
        return 'Go';
      case CodeLangFilter.typescript:
        return 'TypeScript';
      case CodeLangFilter.all:
        return '其他';
    }
  }

  /// 用当前的 Markdown + 语言过滤重新解析并渲染
  void _rebuildContent() {
    final filteredMd = _applyLangFilter(_rawMd);

    final tocList = <Toc>[];
    final widgets =
        _generator.buildWidgets(filteredMd, config: _config, onTocList: (l) {
      tocList.addAll(l);
    });
    _headingKeys.clear();
    final headingIndexes = <int>{};
    final flat = <TocEntry>[];
    for (final toc in tocList) {
      headingIndexes.add(toc.widgetIndex);
      final level = headingTag2Level[toc.node.headingConfig.tag] ?? 1;
      final title = _nodeText(toc.node).trim().replaceAll('\n', ' ');
      flat.add(TocEntry(level: level, title: title, widgetIndex: toc.widgetIndex));
      _headingKeys[toc.widgetIndex] = GlobalKey();
    }
    final content = <Widget>[];
    for (var i = 0; i < widgets.length; i++) {
      final key = _headingKeys[i];
      content.add(
          key == null ? widgets[i] : KeyedSubtree(key: key, child: widgets[i]));
    }

    setState(() {
      _content = content;
      _tocRoot = buildTocTree(flat);
    });
  }

  void _onScroll() {
    final max = _controller.position.maxScrollExtent;
    if (max <= 0) return;
    final ratio = (_controller.offset / max).clamp(0.0, 1.0);
    if (ratio >= 0.95 && !_isRead) {
      _isRead = true;
      widget.notifier.bump();
    }
    final now = DateTime.now();
    if (now.difference(_lastSave) >= const Duration(seconds: 2)) {
      _lastSave = now;
      widget.store.saveProgress(widget.article.id, ratio, _isRead);
    }
  }

  @override
  void dispose() {
    if (_controller.hasClients && _controller.position.maxScrollExtent > 0) {
      final ratio = (_controller.offset / _controller.position.maxScrollExtent)
          .clamp(0.0, 1.0);
      widget.store.saveProgress(widget.article.id, ratio, _isRead);
      widget.notifier.bump();
      // 阅读即打卡
      final now = DateTime.now();
      widget.store.checkin(
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}');
    }
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showNotes() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NotesSheet(
          store: widget.store,
          notifier: widget.notifier,
          articleId: widget.article.id),
    );
  }

  /// 打开目录树（页内定位，不跳转页面）
  void _showToc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _TocSheet(
        roots: _tocRoot,
        onSelect: (entry) {
          Navigator.of(context).pop();
          _scrollToHeading(entry.widgetIndex);
        },
      ),
    );
  }

  /// 平滑滚动到指定标题（当前页内，不做路由跳转）
  void _scrollToHeading(int widgetIndex) {
    final ctx = _headingKeys[widgetIndex]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.article.title),
        actions: [
          // 代码语言切换
          PopupMenuButton<CodeLangFilter>(
            tooltip: '代码语言过滤',
            icon: const Icon(Icons.translate),
            onSelected: (filter) {
              if (_langFilter == filter) return;
              setState(() => _langFilter = filter);
              _rebuildContent();
            },
            itemBuilder: (_) {
              return CodeLangFilter.values.map((f) {
                final selected = _langFilter == f;
                return PopupMenuItem<CodeLangFilter>(
                  value: f,
                  child: Row(
                    children: [
                      Icon(
                        selected ? Icons.check : Icons.circle_outlined,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(f.label),
                    ],
                  ),
                );
              }).toList();
            },
          ),
          if (_problems.isNotEmpty)
            PopupMenuButton<_ProblemAction>(
              tooltip: '相关题目',
              icon: const Icon(Icons.code),
              onSelected: (action) async {
                switch (action.type) {
                  case _ProblemActionType.open:
                    launchUrl(Uri.parse(action.problem.url),
                        mode: LaunchMode.externalApplication);
                  case _ProblemActionType.favorite:
                    await widget.store.toggleProblemFavorite(
                      url: action.problem.url,
                      label: action.problem.label,
                    );
                    widget.notifier.bump();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('已收藏: ${action.problem.label}'),
                        ),
                      );
                    }
                }
              },
              itemBuilder: (_) {
                final items = <PopupMenuItem<_ProblemAction>>[];
                items.add(PopupMenuItem(
                  enabled: false,
                  child: Text('相关题目',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          )),
                ));
                for (final p in _problems) {
                  items.add(PopupMenuItem(
                    value: _ProblemAction(
                        problem: p, type: _ProblemActionType.open),
                    child: Row(
                      children: [
                        const Icon(Icons.open_in_new, size: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text(p.label)),
                      ],
                    ),
                  ));
                  items.add(PopupMenuItem(
                    value: _ProblemAction(
                        problem: p, type: _ProblemActionType.favorite),
                    child: Row(
                      children: [
                        const Icon(Icons.favorite_border, size: 16),
                        const SizedBox(width: 8),
                        Text('收藏 ${p.label}'),
                      ],
                    ),
                  ));
                }
                return items;
              },
            ),
          if (_tocRoot.isNotEmpty)
            IconButton(
              tooltip: '目录',
              icon: const Icon(Icons.segment),
              onPressed: _showToc,
            ),
          IconButton(
            icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () async {
              await widget.store.toggleBookmark(widget.article.id);
              if (!mounted) return;
              setState(() => _bookmarked = !_bookmarked);
              widget.notifier.bump();
            },
          ),
          IconButton(icon: const Icon(Icons.note_add), onPressed: _showNotes),
        ],
      ),
      body: _content.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SelectionArea(
              child: SingleChildScrollView(
                controller: _controller,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _content,
                ),
              ),
            ),
    );
  }
}

/// 目录树节点
class TocEntry {
  final int level; // h1=1 ... h6=6
  final String title;
  final int widgetIndex; // 对应 _content 中的位置
  final List<TocEntry> children = [];
  TocEntry(
      {required this.level, required this.title, required this.widgetIndex});
}

/// 把扁平标题列表按层级组装成树
List<TocEntry> buildTocTree(List<TocEntry> flat) {
  final roots = <TocEntry>[];
  final stack = <TocEntry>[];
  for (final entry in flat) {
    while (stack.isNotEmpty && stack.last.level >= entry.level) {
      stack.removeLast();
    }
    if (stack.isEmpty) {
      roots.add(entry);
    } else {
      stack.last.children.add(entry);
    }
    stack.add(entry);
  }
  return roots;
}

/// 从 SpanNode 树中提取纯文本
String _nodeText(SpanNode node) {
  if (node is TextNode) return node.text;
  if (node is ElementNode) {
    return node.children.map(_nodeText).join();
  }
  return '';
}

/// 目录树弹层：点击条目时通过回调在阅读页内定位，不做页面跳转
class _TocSheet extends StatefulWidget {
  final List<TocEntry> roots;
  final ValueChanged<TocEntry> onSelect;
  const _TocSheet({required this.roots, required this.onSelect});

  @override
  State<_TocSheet> createState() => _TocSheetState();
}

class _TocSheetState extends State<_TocSheet> {
  /// 默认展开第一层
  final _expanded = <int>{};

  @override
  void initState() {
    super.initState();
    for (final root in widget.roots) {
      _expanded.add(root.widgetIndex);
    }
  }

  void _buildRows(List<TocEntry> entries, int depth, List<Widget> rows) {
    for (final entry in entries) {
      final hasChildren = entry.children.isNotEmpty;
      final isExpanded = _expanded.contains(entry.widgetIndex);
      rows.add(Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => widget.onSelect(entry),
          child: Padding(
            padding: EdgeInsets.only(left: 16.0 + depth * 16, right: 8),
            child: ListTile(
              dense: depth > 0,
              title: Text(
                entry.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: depth == 0 ? 15 : 14,
                  fontWeight: depth == 0 ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              trailing: hasChildren
                  ? IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        isExpanded
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: 20,
                      ),
                      onPressed: () => setState(() {
                        isExpanded
                            ? _expanded.remove(entry.widgetIndex)
                            : _expanded.add(entry.widgetIndex);
                      }),
                    )
                  : null,
            ),
          ),
        ),
      ));
      if (hasChildren && isExpanded) {
        _buildRows(entry.children, depth + 1, rows);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    _buildRows(widget.roots, 0, rows);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  const Icon(Icons.format_list_bulleted, size: 18),
                  const SizedBox(width: 6),
                  Text('目录',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(shrinkWrap: true, children: rows),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotesSheet extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  final String articleId;
  const _NotesSheet(
      {required this.store, required this.notifier, required this.articleId});

  @override
  State<_NotesSheet> createState() => _NotesSheetState();
}

class _NotesSheetState extends State<_NotesSheet> {
  final _controller = TextEditingController();
  List<Note> _notes = const [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final notes = await widget.store.notesFor(widget.articleId);
    if (!mounted) return;
    setState(() => _notes = notes);
  }

  Future<void> _save() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await widget.store.addNote(widget.articleId, text);
    widget.notifier.bump();
    _controller.clear();
    await _refresh();
  }

  Future<void> _delete(Note n) async {
    await widget.store.deleteNote(n.id);
    widget.notifier.bump();
    await _refresh();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          left: 16,
          right: 16,
          top: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: _notes.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(8), child: Text('暂无笔记'))
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final n in _notes)
                        ListTile(
                          title: Text(n.content),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(n),
                          ),
                        ),
                    ],
                  ),
          ),
          Row(children: [
            Expanded(
                child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(hintText: '记点什么…'),
                    autofocus: true)),
            TextButton(onPressed: _save, child: const Text('保存')),
          ]),
        ],
      ),
    );
  }
}

class _CodeBlockWrapper extends StatelessWidget {
  final Widget child;
  final String code;
  final String language;
  final String? sourceArticleId;
  final LibraryStore store;
  final LibraryNotifier notifier;

  const _CodeBlockWrapper({
    required this.child,
    required this.code,
    required this.language,
    required this.sourceArticleId,
    required this.store,
    required this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    final outlineColor = Theme.of(context).colorScheme.outline;
    return GestureDetector(
      // 代码区已交给 SelectionArea 处理长按选中文本，收藏入口改为点击头部
      onTap: () => _showSaveDialog(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8)),
            ),
            child: Row(
              children: [
                Icon(Icons.code, size: 14, color: outlineColor),
                const SizedBox(width: 6),
                Text(language.isEmpty ? 'code' : language,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: outlineColor,
                          fontWeight: FontWeight.w600,
                        )),
                const Spacer(),
                Text('点击收藏',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: outlineColor,
                        )),
                const SizedBox(width: 4),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    iconSize: 16,
                    tooltip: '复制代码',
                    icon: Icon(Icons.copy, color: outlineColor),
                    onPressed: () => _copyCode(context),
                  ),
                ),
              ],
            ),
          ),
          SelectionArea(child: child),
        ],
      ),
    );
  }

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code.trim()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('代码已复制'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _showSaveDialog(BuildContext context) async {
    final controller = TextEditingController();
    final snippet = code.trim();
    // 自动生成默认标题：取第一行非注释代码或 "代码片段"
    String defaultTitle = '代码片段';
    for (final line in snippet.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty &&
          !trimmed.startsWith('//') &&
          !trimmed.startsWith('#') &&
          !trimmed.startsWith('/*')) {
        defaultTitle = trimmed.length > 30
            ? '${trimmed.substring(0, 30)}…'
            : trimmed;
        break;
      }
    }
    controller.text = defaultTitle;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('收藏代码到模板'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: '模板名称',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text('语言: ${language.isEmpty ? '未识别' : language}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      )),
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 160),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    snippet.length > 200
                        ? '${snippet.substring(0, 200)}…'
                        : snippet,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final title = controller.text.trim();
      if (title.isNotEmpty) {
        await store.addSnippet(
          title: title,
          language: language,
          code: snippet,
          sourceArticleId: sourceArticleId,
        );
        notifier.bump();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            // ReaderPage 通过 Navigator.push 压栈，其 context 不在 RootShell 的
            // DefaultTabController 之下，这里不能调用 DefaultTabController.of 跳转
            SnackBar(content: Text('已收藏到模板：$title')),
          );
        }
      }
    }
    controller.dispose();
  }
}

enum _ProblemActionType { open, favorite }

class _ProblemAction {
  final LeetCodeProblem problem;
  final _ProblemActionType type;
  const _ProblemAction({required this.problem, required this.type});
}
