import 'dart:io';

/// 优先使用 file_picker 返回的内存字节；缺失时回退到文件路径读取。
/// macOS 沙盒下若未授予文件访问权限，bytes 与 path 都会不可用。
Future<List<int>?> readPickedBytes(String? path, List<int>? bytes) async {
  if (bytes != null && bytes.isNotEmpty) return bytes;
  if (path == null || path.isEmpty) return null;
  try {
    return await File(path).readAsBytes();
  } catch (_) {
    return null;
  }
}
