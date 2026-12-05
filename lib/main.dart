import 'package:flutter/material.dart';

import 'data/library_notifier.dart';
import 'data/library_store.dart';
import 'data/sqflite_store.dart';
import 'ui/root_shell.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    AlgorithmBookApp(store: SqfliteLibraryStore(), notifier: LibraryNotifier()),
  );
}

class AlgorithmBookApp extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  const AlgorithmBookApp({
    super.key,
    required this.store,
    required this.notifier,
  });

  @override
  State<AlgorithmBookApp> createState() => _AlgorithmBookAppState();
}

class _AlgorithmBookAppState extends State<AlgorithmBookApp> {
  @override
  void initState() {
    super.initState();
    // 初始化失败也照常 bump：降级为无用户数据，阅读功能不受影响
    widget.store.init().then((_) => widget.notifier.bump()).catchError((_) {
      widget.notifier.bump();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '算法小抄',
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: RootShell(store: widget.store, notifier: widget.notifier),
    );
  }
}
