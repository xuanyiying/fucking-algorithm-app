import 'dart:convert';

class ChapterInfo {
  final int number;
  final String name;
  const ChapterInfo(this.number, this.name);
}

class ArticleMeta {
  final int order;
  final String title;
  final String fileName;
  const ArticleMeta(this.order, this.title, this.fileName);
}

ChapterInfo? parseChapterDir(String dirName) {
  final m = RegExp(r'^第(\d+)章-(.+)$').firstMatch(dirName);
  if (m == null) return null;
  return ChapterInfo(int.parse(m.group(1)!), m.group(2)!);
}

ArticleMeta? parseArticleFile(String fileName) {
  if (!fileName.endsWith('.md')) return null;
  final base = fileName.substring(0, fileName.length - 3);
  final m = RegExp(r'^(\d+)\.(\d+)\s*-\s*(.+?)\s*$').firstMatch(base);
  if (m == null) return null;
  return ArticleMeta(int.parse(m.group(2)!), m.group(3)!, fileName);
}

List<String> sortArticleNames(List<String> names) {
  final parsed = names.map((n) => (n, parseArticleFile(n))).toList();
  parsed.sort((a, b) {
    final oa = a.$2?.order ?? 9999;
    final ob = b.$2?.order ?? 9999;
    return oa.compareTo(ob);
  });
  return parsed.map((e) => e.$1).toList();
}

String cleanArticle(String raw) {
  final lines = raw.split('\n');
  final out = <String>[];
  var i = 0;
  var titleRemoved = false;
  var removingNotice = false;
  while (i < lines.length) {
    final line = lines[i];
    if (line.contains("<p align='center'") || line.contains('<p align="center"')) {
      while (i < lines.length && !lines[i].contains('</p>')) {
        i++;
      }
      i++;
      continue;
    }
    if (RegExp(r'^相关推荐[：:]').hasMatch(line)) {
      i++;
      while (i < lines.length && RegExp(r'^\s*\*').hasMatch(lines[i])) {
        i++;
      }
      continue;
    }
    if (RegExp(r'^通知[：:]').hasMatch(line)) {
      removingNotice = true;
      i++;
      continue;
    }
    if (removingNotice) {
      if (line.trim().isEmpty) removingNotice = false;
      i++;
      continue;
    }
    if (!titleRemoved && RegExp(r'^\s*# ').hasMatch(line)) {
      titleRemoved = true;
      i++;
      continue;
    }
    out.add(line);
    i++;
  }
  // 开头空行与孤儿分隔线（原相关推荐块后的 ---）
  while (out.isNotEmpty &&
      (out.first.trim().isEmpty ||
          RegExp(r'^\s*(-{3,}|\*{3,}|_{3,})\s*$').hasMatch(out.first))) {
    out.removeAt(0);
  }
  return out.join('\n');
}

class RewriteResult {
  final String markdown;
  final Set<String> images; // 相对仓库根、已解码，如 pictures/正则/1.jpeg
  const RewriteResult(this.markdown, this.images);
}

final _imgRe = RegExp(r'!\[([^\]]*)\]\(([^)]+)\)');

// 仅解码 %XX 转义（按 UTF-8 还原多字节字符），未编码的中文/空格原样保留。
// Uri.decodeFull 会对未编码中文抛异常，故不用。
String _decodePercentEscapes(String s) {
  return s.replaceAllMapped(RegExp('(?:%[0-9A-Fa-f]{2})+'), (m) {
    final bytes = <int>[];
    for (final e
        in RegExp(r'%([0-9A-Fa-f]{2})').allMatches(m.group(0)!)) {
      bytes.add(int.parse(e.group(1)!, radix: 16));
    }
    return utf8.decode(bytes, allowMalformed: true);
  });
}

RewriteResult rewriteImages(String md) {
  final images = <String>{};
  final out = md.replaceAllMapped(_imgRe, (m) {
    final alt = m.group(1)!;
    final url = m.group(2)!.trim();
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return m.group(0)!;
    }
    // 同时处理 ../pictures/ (正斜杠) 和 ..\pictures\ (反斜杠 Windows 风格)
    final normalized = url.replaceAll(r'\', '/');
    if (!normalized.startsWith('../pictures/')) return m.group(0)!;
    final rel = _decodePercentEscapes(normalized.substring('../'.length));
    images.add(rel);
    return '![$alt](assets/$rel)';
  });
  return RewriteResult(out, images);
}
