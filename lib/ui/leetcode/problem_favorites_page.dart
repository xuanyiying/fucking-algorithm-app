import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';

class ProblemFavoritesPage extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  const ProblemFavoritesPage({
    super.key,
    required this.store,
    required this.notifier,
  });

  @override
  State<ProblemFavoritesPage> createState() => _ProblemFavoritesPageState();
}

class _ProblemFavoritesPageState extends State<ProblemFavoritesPage> {
  List<LeetCodeFavorite> _favs = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final favs = await widget.store.problemFavorites();
    if (!mounted) return;
    setState(() => _favs = favs);
  }

  Future<void> _remove(LeetCodeFavorite fav) async {
    await widget.store.toggleProblemFavorite(url: fav.url, label: fav.label);
    widget.notifier.bump();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('收藏题目 (${_favs.length})')),
      body: ListenableBuilder(
        listenable: widget.notifier,
        builder: (_, _) {
          if (_favs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.favorite_border,
                      size: 56, color: colorScheme.outlineVariant),
                  const SizedBox(height: 12),
                  Text('还没有收藏的题目',
                      style: TextStyle(color: colorScheme.outline)),
                  const SizedBox(height: 4),
                  Text('在搜索或阅读页面点击心形图标收藏',
                      style: TextStyle(
                          color: colorScheme.outline, fontSize: 12)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: _favs.length,
            itemBuilder: (context, idx) => _FavTile(
              fav: _favs[idx],
              onRemove: () => _remove(_favs[idx]),
            ),
          );
        },
      ),
    );
  }
}

class _FavTile extends StatelessWidget {
  final LeetCodeFavorite fav;
  final VoidCallback onRemove;
  const _FavTile({required this.fav, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final numMatch = RegExp(r'^(\d+)').firstMatch(fav.label.trim());
    final num = numMatch?.group(1) ?? '';
    final name = numMatch != null
        ? fav.label.substring(numMatch.end).replaceFirst('.', '').trim()
        : fav.label;

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colorScheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(num.isEmpty ? '?' : num,
            style: TextStyle(
              fontSize: num.length > 3 ? 11 : 13,
              fontWeight: FontWeight.w700,
              color: colorScheme.onTertiaryContainer,
            )),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        fav.url,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, color: colorScheme.outline),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.open_in_new, size: 20),
            tooltip: '打开 LeetCode',
            onPressed: () => launchUrl(Uri.parse(fav.url),
                mode: LaunchMode.externalApplication),
          ),
          IconButton(
            icon: Icon(Icons.favorite, size: 20, color: colorScheme.tertiary),
            tooltip: '取消收藏',
            onPressed: onRemove,
          ),
        ],
      ),
      onTap: () => launchUrl(Uri.parse(fav.url),
          mode: LaunchMode.externalApplication),
    );
  }
}
