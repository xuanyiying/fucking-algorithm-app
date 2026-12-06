import 'package:flutter/material.dart';

/// 页内标题：四个一级页面共用，保证标题层级与间距一致。
///
/// 顶部 AppBar 只承载品牌与全局操作，页面标题统一由本组件在内容区顶部呈现，
/// 避免出现「根 AppBar + 页内 AppBar」双层导航栏。
class PageHeader extends StatelessWidget {
  final String title;
  final String meta;
  final Widget? trailing;
  const PageHeader({
    super.key,
    required this.title,
    required this.meta,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      // 只固定纵向节奏；左右边距交给各页面的容器，避免与列表内边距叠加
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  meta,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: cs.outline,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
