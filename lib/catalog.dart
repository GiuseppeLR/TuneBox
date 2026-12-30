import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'models.dart';

/// 从 assets/catalog.json（由 WinForms 版的 Catalog 导出的同源目录）加载工具目录。
Future<List<ToolItem>> loadCatalog() async {
  final s = await rootBundle.loadString('assets/catalog.json');
  final list = jsonDecode(s) as List;
  return list
      .map((e) => ToolItem.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}
