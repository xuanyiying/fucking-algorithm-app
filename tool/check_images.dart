import 'dart:io';

void main() {
  final contentDir = Directory('assets/content');
  final assetsDir = Directory('assets');

  final allImagesInMd = <String>{};
  final badPaths = <(String article, String rawPath)>[];

  for (final chapter in contentDir.listSync().whereType<Directory>()) {
    for (final entity in chapter.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.md')) continue;
      final md = entity.readAsStringSync();
      final imgRe = RegExp(r'!\[([^\]]*)\]\(([^)]+)\)');
      for (final m in imgRe.allMatches(md)) {
        final url = m.group(2)!.trim();
        if (url.startsWith('http://') || url.startsWith('https://')) continue;
        final normalized = url.replaceAll(r'\', '/');
        if (normalized.startsWith('assets/')) {
          allImagesInMd.add(normalized.substring('assets/'.length));
        } else if (normalized.startsWith('../pictures/')) {
          allImagesInMd.add(normalized.substring('../'.length));
        } else {
          badPaths.add((entity.path.replaceFirst('assets/content/', ''), url));
        }
      }
    }
  }

  final existingFiles = <String>{};
  if (assetsDir.existsSync()) {
    for (final f in assetsDir.listSync(recursive: true).whereType<File>()) {
      final rel = f.path.replaceFirst('assets/', '').replaceAll(r'\', '/');
      if (rel.startsWith('content/')) continue;
      existingFiles.add(rel);
    }
  }

  final missing = allImagesInMd.difference(existingFiles).toList()..sort();
  final unused = existingFiles.difference(allImagesInMd).toList()..sort();

  print('=== Markdown 引用的图片总数: ${allImagesInMd.length} ===');
  print('=== assets 下图片实际文件总数: ${existingFiles.length} ===');
  print('');
  
  if (missing.isNotEmpty) {
    print('❌ 缺失文件 (${missing.length}):');
    for (final p in missing) print('   $p');
    print('');
  } else {
    print('✅ 所有引用的图片文件都存在！');
    print('');
  }
  
  if (badPaths.isNotEmpty) {
    print('⚠️  未识别的图片路径 (${badPaths.length}):');
    for (final (article, path) in badPaths) print('   [$article] $path');
    print('');
  }
  
  if (unused.isNotEmpty) {
    print('📦 未被引用但存在的文件 (${unused.length}):');
    for (final p in unused) print('   $p');
  }
}
