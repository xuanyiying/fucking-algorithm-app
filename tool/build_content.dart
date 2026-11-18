// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:algorithm_book_app/src/content/pipeline.dart';

/// 用法: dart run tool/build_content.dart <源仓库路径>
Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('用法: dart run tool/build_content.dart <源仓库路径>');
    exit(2);
  }
  final repo = Directory(args[0]);
  if (!repo.existsSync()) {
    stderr.writeln('源仓库不存在: ${repo.path}');
    exit(2);
  }
  final appRoot = File.fromUri(Platform.script).parent.parent.path;
  if (!File('$appRoot/pubspec.yaml').existsSync()) {
    stderr.writeln('无法定位 App 根目录（应为 tool/ 的上一级）: $appRoot');
    exit(2);
  }
  final contentDir = Directory('$appRoot/assets/content');
  final picturesDir = Directory('$appRoot/assets/pictures');
  final picturesAutoDir = Directory('$appRoot/assets/pictures_auto');
  if (contentDir.existsSync()) contentDir.deleteSync(recursive: true);
  if (picturesDir.existsSync()) picturesDir.deleteSync(recursive: true);
  if (picturesAutoDir.existsSync()) picturesAutoDir.deleteSync(recursive: true);
  contentDir.createSync(recursive: true);
  picturesAutoDir.createSync(recursive: true);

  final chapterDirs = repo
      .listSync()
      .whereType<Directory>()
      .map((d) {
        final name =
            d.uri.pathSegments.where((s) => s.isNotEmpty).last;
        return (dir: d, info: parseChapterDir(name), name: name);
      })
      .where((e) => e.info != null)
      .toList()
    ..sort((a, b) => a.info!.number.compareTo(b.info!.number));

  final warnings = <String>[];
  final allImages = <String>{};
  final chaptersJson = <Map<String, dynamic>>[];
  final contentFiles = <String>[];
  final pendingArticles = <(File article, String markdown)>[];
  var articleCount = 0;

  for (final e in chapterDirs) {
    final dir = e.dir;
    final info = e.info!;
    final files = dir
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.where((s) => s.isNotEmpty).last)
        .where((n) => n.endsWith('.md'))
        .toList();
    files.sort((a, b) {
      final oa = parseArticleFile(a)?.order ?? 9999;
      final ob = parseArticleFile(b)?.order ?? 9999;
      return oa.compareTo(ob);
    });
    final articlesJson = <Map<String, dynamic>>[];
    for (final name in files) {
      final meta = parseArticleFile(name);
      if (meta == null) {
        warnings.add('跳过无法解析的文件: $name');
        continue;
      }
      final raw = File('${dir.path}/$name').readAsStringSync();
      final cleaned = cleanArticle(raw);
      if (cleaned.trim().isEmpty) {
        warnings.add('跳过空文章: $name');
        continue;
      }
      final rewritten = rewriteImages(cleaned);
      allImages.addAll(rewritten.images);
      final articleId = '${e.name}/$name';
      final outFile = File('${contentDir.path}/$articleId');
      pendingArticles.add((outFile, rewritten.markdown));
      contentFiles.add('assets/content/$articleId');
      articlesJson.add({
        'order': meta.order,
        'title': meta.title,
        'file': name,
        'id': articleId,
      });
      articleCount++;
    }
    chaptersJson.add({
      'number': info.number,
      'name': info.name,
      'dir': e.name,
      'articles': articlesJson,
    });
  }

  // 所有图片改存为纯 ASCII 哈希文件名：中文 asset 路径在部分安卓设备上
  // 无法加载（正文 markdown 却正常，疑似 framework/设备对非 ASCII zip 条目的
  // 处理差异）。哈希化后打包、manifest、运行时三层均为 ASCII，杜绝此类问题。
  String fnv1a64(String s) {
    var h = 0xcbf29ce484222325;
    for (final b in utf8.encode(s)) {
      h ^= b;
      h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    return h.toRadixString(16).padLeft(16, '0');
  }

  final renameMap = <String, String>{};
  for (final rel in allImages) {
    final dot = rel.lastIndexOf('.');
    final ext = dot >= 0 ? rel.substring(dot) : '';
    renameMap[rel] = 'pictures_auto/${fnv1a64(rel)}$ext';
  }

  // markdown 中的图片引用同步改为哈希路径（限定在 (assets/...) 内，避免误替换）
  final finalArticles = <(File article, String markdown)>[];
  for (final (outFile, markdown) in pendingArticles) {
    var out = markdown;
    renameMap.forEach((rel, safe) {
      out = out.replaceAll('(assets/$rel)', '(assets/$safe)');
    });
    finalArticles.add((outFile, out));
  }
  for (final (outFile, markdown) in finalArticles) {
    outFile.createSync(recursive: true);
    outFile.writeAsStringSync(markdown);
  }

  final imageFiles = <String>[];
  for (final entry in renameMap.entries) {
    final src = File('${repo.path}/${entry.key}');
    if (!src.existsSync()) {
      warnings.add('图片缺失(跳过): ${entry.key}');
      continue;
    }
    final dst = File('$appRoot/assets/${entry.value}');
    dst.createSync(recursive: true);
    src.copySync(dst.path);
    imageFiles.add('assets/${entry.value}');
  }

  File('${contentDir.path}/index.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({'chapters': chaptersJson}));
  contentFiles.add('assets/content/index.json');

  // 重写 pubspec assets 段（逐文件列出，规避目录声明不含子目录的陷阱）
  final pubspec = File('$appRoot/pubspec.yaml');
  final text = pubspec.readAsStringSync();
  final begin = text.indexOf('# ASSETS-BEGIN');
  final end = text.indexOf('# ASSETS-END');
  if (begin < 0 || end < 0) {
    stderr.writeln('pubspec.yaml 缺少 ASSETS-BEGIN/END 标记');
    exit(2);
  }
  // pubspec 的 asset 路径直接使用原始 UTF-8 字符。
  // 注意：不能用 Uri.encodeFull 百分号编码——gradle 打包会按编码名存文件，
  // 而 AssetManifest 与运行时请求用解码名，导致 Android 上中文路径图片全部加载失败。
  final listing = [...contentFiles, ...imageFiles]
      .map((p) => '    - $p')
      .join('\n');
  pubspec.writeAsStringSync(text.replaceRange(
      begin,
      end,
      '# ASSETS-BEGIN (auto-generated by tool/build_content.dart)\n$listing\n    '));

  print('完成: ${chaptersJson.length} 章, $articleCount 篇文章, ${imageFiles.length} 张图片');
  for (final w in warnings) {
    print('警告: $w');
  }
}
