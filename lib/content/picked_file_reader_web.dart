/// Web 平台没有本地文件路径，直接使用 file_picker 返回的内存字节。
Future<List<int>?> readPickedBytes(String? path, List<int>? bytes) async => bytes;
