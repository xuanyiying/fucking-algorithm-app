import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/library_notifier.dart';
import '../data/library_store.dart';
import 'bookmarks/bookmarks_page.dart';
import 'catalog/catalog_page.dart';
import 'checkin/checkin_page.dart';
import 'leetcode/leetcode_search_page.dart';
import 'search/search_page.dart';
import 'snippets/snippets_page.dart';

class RootShell extends StatelessWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  // rootBundle 不是 const，不能作默认参数值，用可空参数 + 初始化列表
  RootShell(
      {super.key,
      AssetBundle? bundle,
      required this.store,
      required this.notifier})
      : bundle = bundle ?? rootBundle;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('算法小抄'),
          actions: [
            IconButton(
              icon: const Icon(Icons.code),
              tooltip: '算法题搜索',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => LeetCodeSearchPage(
                      bundle: bundle, store: store, notifier: notifier))),
            ),
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: '全文搜索',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SearchPage(
                      bundle: bundle, store: store, notifier: notifier))),
            ),
          ],
        ),
        body: TabBarView(children: [
          CatalogPage(bundle: bundle, store: store, notifier: notifier),
          BookmarksPage(store: store, notifier: notifier, bundle: bundle),
          SnippetsPage(store: store, notifier: notifier),
          CheckinPage(store: store, notifier: notifier),
        ]),
        bottomNavigationBar: const TabBar(tabs: [
          Tab(icon: Icon(Icons.menu_book), text: '目录'),
          Tab(icon: Icon(Icons.bookmark), text: '书签'),
          Tab(icon: Icon(Icons.code), text: '模板'),
          Tab(icon: Icon(Icons.local_fire_department), text: '打卡'),
        ]),
      ),
    );
  }
}
