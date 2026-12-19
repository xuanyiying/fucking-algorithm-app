import 'package:flutter/material.dart';
import 'package:flutter_highlight/themes/a11y-light.dart';
import 'package:markdown_widget/markdown_widget.dart';

/// 以 Markdown 格式渲染笔记内容，复用阅读器的代码高亮主题。
class MarkdownNoteView extends StatefulWidget {
  final String content;

  /// 紧凑展示时的最大高度（如书签页笔记列表），超出部分裁剪。
  final double? maxHeight;

  const MarkdownNoteView({
    super.key,
    required this.content,
    this.maxHeight,
  });

  @override
  State<MarkdownNoteView> createState() => _MarkdownNoteViewState();
}

class _MarkdownNoteViewState extends State<MarkdownNoteView> {
  late List<Widget> _widgets;

  static final _config = MarkdownConfig(configs: [
    PreConfig(theme: a11yLightTheme),
  ]);

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(covariant MarkdownNoteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content != widget.content) _build();
  }

  void _build() {
    _widgets = MarkdownGenerator().buildWidgets(
      widget.content.trim().isEmpty ? '（空）' : widget.content,
      config: _config,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _widgets,
    );
    if (widget.maxHeight == null) return content;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight!),
      child: ClipRect(child: content),
    );
  }
}
