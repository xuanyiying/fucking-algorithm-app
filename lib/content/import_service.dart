import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../data/library_store.dart';
import 'picked_file_reader_io.dart' if (dart.library.html) 'picked_file_reader_web.dart';

/// 导入结果，便于向用户区分「未选择」「读取失败」「成功」等情况。
class ImportResult {
  final int imported;
  final int failed;

  const ImportResult({required this.imported, required this.failed});

  String get message {
    if (imported > 0) {
      return failed > 0
          ? '已导入 $imported 篇，$failed 个文件读取失败'
          : '已导入 $imported 篇文章';
    }
    if (failed > 0) return '$failed 个文件无法读取或格式不支持';
    return '未选择文件';
  }
}

/// Markdown 文件导入服务：选择本地 .md 文件，解析标题后存入本地数据库。
class ImportService {
  final LibraryStore store;

  const ImportService(this.store);

  /// 打开文件选择器并导入。
  ///
  /// 安卓文件管理器普遍不识别 text/markdown MIME，因此不使用
  /// FileType.custom 过滤，改为 FileType.any 后在 Dart 侧判断扩展名。
  Future<ImportResult> pickAndImport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return const ImportResult(imported: 0, failed: 0);
    }

    var imported = 0;
    var failed = 0;
    for (final file in result.files) {
      final fileName = file.name;
      if (!_isMarkdown(fileName)) {
        failed++;
        continue;
      }

      // 安卓上 file_picker 常返回 bytes == null，需回退到 path 读取
      final bytes = await readPickedBytes(file.path, file.bytes);
      if (bytes == null || bytes.isEmpty) {
        failed++;
        continue;
      }

      final content = utf8.decode(bytes, allowMalformed: true);
      if (content.trim().isEmpty) {
        failed++;
        continue;
      }

      final title = _extractTitle(content, fileName);
      final existing = await store.findImportedByFileName(fileName);
      if (existing != null) {
        await store.deleteImportedArticle(existing.id);
      }
      await store.addImportedArticle(
        title: title,
        fileName: fileName,
        content: content,
      );
      imported++;
    }
    return ImportResult(imported: imported, failed: failed);
  }

  bool _isMarkdown(String fileName) {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.md') || lower.endsWith('.markdown');
  }

  /// 优先取一级标题作为文章标题，否则退化为去掉扩展名的文件名。
  String _extractTitle(String content, String fileName) {
    final h1 = RegExp(r'^#\s+(.+)$', multiLine: true).firstMatch(content);
    if (h1 != null) {
      final raw = h1.group(1)!.trim();
      final cleaned = raw
          .replaceAllMapped(
            RegExp(r'\[([^\]]+)\]\([^)]+\)'),
            (m) => m.group(1) ?? '',
          )
          .replaceAll(RegExp(r'[*_`]'), '')
          .trim();
      if (cleaned.isNotEmpty) return cleaned;
    }
    return fileName.replaceFirst(RegExp(r'\.(md|markdown)$', caseSensitive: false), '');
  }
}
