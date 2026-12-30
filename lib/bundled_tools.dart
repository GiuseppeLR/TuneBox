import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'ps.dart' show appDirPath, systemExe;

/// 随应用分发的便携小工具文件名（打包在 assets/bundled_tools.zip 中，zip 根目录即这些文件）。
/// 首次启动时若 exe 同级 tools 目录缺少其中某个文件，则解压 zip 补齐；已存在的不覆盖。
const kBundledTools = <String>[
  'cpuz_x64.exe',
  'nvidiaProfileInspector.exe',
  'rufus.exe',
  'BlueScreenViewx64.exe',
  'coretemp64.exe',
  'c2clatency.exe',
  'superpi.exe',
  'batteryinfoview.exe',
  'desktopok.exe',
  'keytweak.exe',
  'mousetester.exe',
  'mouserate.exe',
  'h2testw.exe',
];

bool _hasFile(String path) {
  try {
    final f = File(path);
    return f.existsSync() && f.lengthSync() > 0;
  } catch (_) {
    return false;
  }
}

/// 把内置小工具补齐到 exe 同级的 tools 目录（只补缺失的文件），返回本次补齐的文件名列表。
Future<List<String>> ensureBundledTools() async {
  final appDir = appDirPath();
  final toolsDir = Directory(p.join(appDir, 'tools'));
  try {
    if (!toolsDir.existsSync()) toolsDir.createSync(recursive: true);
  } catch (_) {
    return const [];
  }
  final missing = kBundledTools
      .where((n) => !_hasFile(p.join(toolsDir.path, n)))
      .toList(growable: false);
  if (missing.isEmpty) return const [];

  Directory? temp;
  try {
    // 取出内嵌的 zip（写到 data 下缓存，避免每次从 assets 读大文件）
    final zipFile = File(p.join(appDir, 'data', 'bundled_tools.zip'));
    if (!_hasFile(zipFile.path)) {
      final data = await rootBundle.load('assets/bundled_tools.zip');
      zipFile.parent.createSync(recursive: true);
      zipFile.writeAsBytesSync(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    // 用系统自带的 tar (bsdtar) 解压到临时目录，再只拷贝缺失的文件
    temp = Directory(p.join(appDir, 'data', 'bundled_tools_tmp'));
    if (temp.existsSync()) temp.deleteSync(recursive: true);
    temp.createSync(recursive: true);
    final r = await Process.run(systemExe('tar.exe'), ['-xf', zipFile.path, '-C', temp.path]);
    if (r.exitCode != 0) return const [];

    final added = <String>[];
    for (final n in missing) {
      final from = File(p.join(temp.path, n));
      if (!_hasFile(from.path)) continue;
      try {
        from.copySync(p.join(toolsDir.path, n));
        added.add(n);
      } catch (_) {}
    }
    return added;
  } catch (_) {
    return const [];
  } finally {
    try {
      if (temp != null && temp.existsSync()) temp.deleteSync(recursive: true);
    } catch (_) {}
  }
}
