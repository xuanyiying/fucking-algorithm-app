import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../content/import_service.dart';
import '../data/library_notifier.dart';
import '../data/library_store.dart';
import 'bookmarks/bookmarks_page.dart';
import 'catalog/catalog_page.dart';
import 'checkin/checkin_page.dart';
import 'search/search_page.dart';
import 'snippets/snippets_page.dart';

/// 底部导航项：未选中线性图标 / 选中实心图标
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  // 选中态是否用火橙：打卡在应用内统一以火橙表达
  final bool useTertiary;
  const _NavItem(
    this.icon,
    this.activeIcon,
    this.label, {
    this.useTertiary = false,
  });
}

const _navItems = [
  _NavItem(Icons.menu_book_outlined, Icons.menu_book_rounded, '目录'),
  _NavItem(Icons.bookmark_border_rounded, Icons.bookmark_rounded, '书签'),
  _NavItem(Icons.data_object_outlined, Icons.data_object_rounded, '模板'),
  _NavItem(
    Icons.local_fire_department_outlined,
    Icons.local_fire_department_rounded,
    '打卡',
    useTertiary: true,
  ),
];

class RootShell extends StatefulWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  // rootBundle 不是 const，不能作默认参数值，用可空参数 + 初始化列表
  RootShell({
    super.key,
    AssetBundle? bundle,
    required this.store,
    required this.notifier,
  }) : bundle = bundle ?? rootBundle;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: _navItems.length,
    vsync: this,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _importMd(BuildContext context) async {
    try {
      final result = await ImportService(widget.store).pickAndImport();
      if (!context.mounted) return;
      widget.notifier.bump();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      if (result.imported > 0) _tabController.animateTo(0);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = cs.brightness == Brightness.dark;
    final bundle = widget.bundle;
    final store = widget.store;
    final notifier = widget.notifier;
    return Scaffold(
      appBar: AppBar(
        // 与底部导航同一条 1px 分隔线，让上下两条栏读作同一个外框
        shape: Border(
          bottom: BorderSide(
            color: cs.outlineVariant.withValues(alpha: isDark ? 0.7 : 0.45),
            width: 1,
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 品牌徽标：墨蓝底 + 代码符号
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '</>',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text('算法小抄'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_upload_outlined),
            tooltip: '导入 Markdown 文件',
            onPressed: () => _importMd(context),
          ),
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: '搜索',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SearchPage(
                  bundle: bundle,
                  store: store,
                  notifier: notifier,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          CatalogPage(bundle: bundle, store: store, notifier: notifier),
          BookmarksPage(store: store, notifier: notifier, bundle: bundle),
          SnippetsPage(store: store, notifier: notifier),
          CheckinPage(store: store, notifier: notifier),
        ],
      ),
      bottomNavigationBar: _SlidingNavBar(controller: _tabController),
    );
  }
}

/// 滑动选中式底部导航：选中背景为独立滑块，沿轨道连续移动，
/// 图标形态与文字粗细随滑动进度同步过渡。
class _SlidingNavBar extends StatelessWidget {
  final TabController controller;
  const _SlidingNavBar({required this.controller});

  void _select(int index) {
    if (controller.index == index) return;
    HapticFeedback.selectionClick();
    controller.animateTo(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = cs.brightness == Brightness.dark;
    // 与根 AppBar 的分隔线保持同一套透明度
    final hairline = cs.outlineVariant.withValues(alpha: isDark ? 0.7 : 0.45);
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          // 深色下用略微抬升的表面色，避免纯黑底与页面内容粘连
          color: isDark ? cs.surfaceContainerLow : cs.surface,
          border: Border(top: BorderSide(color: hairline, width: 1)),
        ),
        child: SizedBox(
          height: 62,
          child: AnimatedBuilder(
            animation: controller.animation!,
            builder: (context, _) {
              final value = controller.animation!.value;
              // 滑块强调色在相邻两项之间连续插值，跨到打卡时平滑转为火橙
              final last = _navItems.length - 1;
              final raw = value.floor();
              final i0 = raw.clamp(0, last).toInt();
              final i1 = (i0 + 1).clamp(0, last);
              final accent = Color.lerp(
                _accentAt(cs, i0),
                _accentAt(cs, i1),
                value - i0,
              )!;
              return LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth = constraints.maxWidth / _navItems.length;
                  const pillInset = 10.0;
                  return Stack(
                    children: [
                      // 滑块：宽高随轨道固定，仅横向移动
                      Positioned(
                        left: value * itemWidth + pillInset,
                        top: 8,
                        width: itemWidth - pillInset * 2,
                        height: 46,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            // 深色底上提高填充与描边的不透明度，保证滑块可辨识
                            color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: accent.withValues(
                                alpha: isDark ? 0.32 : 0.16,
                              ),
                            ),
                            // 浅色用下投影，深色改用无偏移光晕（暗底上投影不可见）
                            boxShadow: isDark
                                ? [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.16),
                                      blurRadius: 14,
                                      spreadRadius: -2,
                                    ),
                                  ]
                                : [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.08),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < _navItems.length; i++)
                            Expanded(
                              child: _NavButton(
                                item: _navItems[i],
                                accent: _accentAt(cs, i),
                                // 距当前滑动位置的接近度，用于连续过渡
                                progress: (1 - (value - i).abs()).clamp(
                                  0.0,
                                  1.0,
                                ),
                                onTap: () => _select(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

Color _accentAt(ColorScheme cs, int index) =>
    _navItems[index].useTertiary ? cs.tertiary : cs.primary;

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final Color accent;
  final double progress;
  final VoidCallback onTap;
  const _NavButton({
    required this.item,
    required this.accent,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = cs.brightness == Brightness.dark;
    final active = progress > 0.5;
    // 深色底上 outline 偏暗，未选中态改用 onSurfaceVariant 保证可读性
    final base = isDark ? cs.onSurfaceVariant : cs.outline;
    final color = Color.lerp(base, accent, progress)!;
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        // 与全应用其它可点区域一致：提供水波反馈
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.scale(
                scale: 1 + 0.08 * progress,
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  size: 23,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: FontWeight.lerp(
                    FontWeight.w500,
                    FontWeight.w700,
                    progress,
                  ),
                  color: color,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
