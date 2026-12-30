import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'models.dart';
import 'ps.dart';

class _InstallEntry {
  final String displayName;
  final String? location;
  final String? iconPath;

  _InstallEntry(this.displayName, this.location, this.iconPath);
}

/// 工具探测：自定义路径 → 便携目录 → 常见安装路径 → PATH → 卸载注册表安装位置。
class ToolScanner {
  final String appDir;
  late final String toolsDir = p.join(appDir, 'tools');
  late final String configPath = p.join(appDir, 'data', 'custom-paths.txt');
  final Map<String, String> custom = {};

  ToolScanner(this.appDir) {
    _loadCustom();
  }

  // ---------------- 自定义路径 ----------------

  void _loadCustom() {
    try {
      final f = File(configPath);
      if (!f.existsSync()) return;
      for (final line in f.readAsLinesSync(encoding: utf8)) {
        final i = line.indexOf('|');
        if (i <= 0) continue;
        final id = line.substring(0, i).trim();
        final path = line.substring(i + 1).trim();
        if (id.isNotEmpty && path.isNotEmpty) custom[id] = path;
      }
    } catch (_) {}
  }

  void _saveCustom() {
    try {
      final f = File(configPath);
      f.parent.createSync(recursive: true);
      final ids = custom.keys.toList()..sort();
      final sb = StringBuffer();
      for (final id in ids) {
        sb.writeln('$id|${custom[id]}');
      }
      f.writeAsStringSync(sb.toString(), encoding: utf8);
    } catch (_) {}
  }

  void setCustomPath(String id, String path) {
    custom[id] = path;
    _saveCustom();
  }

  bool hasCustomPath(String id) => custom.containsKey(id);

  // ---------------- 扫描 ----------------

  Future<List<ToolState>> scan(List<ToolItem> items) async {
    final local = _buildLocalIndex();
    final installs = await _readInstalls();

    final result = <ToolState>[];
    final pending = <ToolState>[];

    for (final item in items) {
      final st = ToolState(item);
      if (!item.isTool) {
        st.found = true;
        st.builtin = true;
        st.path = item.isSpecial ? '内置操作' : item.command;
        result.add(st);
        continue;
      }

      String? found;
      final cp = custom[item.id];
      if (cp != null && cp.isNotEmpty && File(cp).existsSync()) found = cp;

      if (found == null) {
        for (final exe in item.exeNames) {
          final lp = local[exe.toLowerCase()];
          if (lp != null) {
            found = lp;
            break;
          }
        }
      }

      if (found == null) {
        for (final raw in item.probePaths) {
          final ex = _expandEnv(raw);
          if (ex.isNotEmpty && File(ex).existsSync()) {
            found = ex;
            break;
          }
        }
      }

      if (found == null) {
        for (final exe in item.exeNames) {
          final fp = _findOnPath(exe);
          if (fp != null) {
            found = fp;
            break;
          }
        }
      }

      if (found != null) {
        st.found = true;
        st.path = found;
      } else {
        pending.add(st);
      }
      result.add(st);
    }

    _matchInstalls(pending, installs);
    return result;
  }

  static String _expandEnv(String text) {
    if (!text.contains('%')) return text;
    final lower = <String, String>{};
    Platform.environment.forEach((k, v) => lower[k.toLowerCase()] = v);
    return text.replaceAllMapped(RegExp(r'%([^%]+)%'), (m) {
      final v = lower[m.group(1)!.toLowerCase()];
      return v ?? m.group(0)!;
    });
  }

  static String? _findOnPath(String exeName) {
    final pathEnv = Platform.environment['PATH'];
    if (pathEnv == null || pathEnv.isEmpty) return null;
    for (final raw in pathEnv.split(';')) {
      final d = raw.trim().replaceAll('"', '');
      if (d.isEmpty) continue;
      try {
        final candidate = p.join(d, exeName);
        if (File(candidate).existsSync()) return candidate;
      } catch (_) {}
    }
    return null;
  }

  static const _localExtensions = ['.exe', '.bat', '.cmd', '.ps1'];

  Map<String, String> _buildLocalIndex() {
    final index = <String, String>{};
    final root = Directory(toolsDir);
    if (!root.existsSync()) return index;

    final queue = <MapEntry<String, int>>[MapEntry(toolsDir, 0)];
    var head = 0;
    while (head < queue.length) {
      final dir = queue[head].key;
      final depth = queue[head].value;
      head++;

      try {
        final d = Directory(dir);
        for (final ent in d.listSync(followLinks: false)) {
          if (ent is File) {
            final ext = p.extension(ent.path).toLowerCase();
            if (!_localExtensions.contains(ext)) continue;
            final key = p.basename(ent.path).toLowerCase();
            index.putIfAbsent(key, () => ent.path);
          }
        }
        if (depth >= 4) continue;
        for (final ent in d.listSync(followLinks: false)) {
          if (ent is Directory) queue.add(MapEntry(ent.path, depth + 1));
        }
      } catch (_) {}
    }
    return index;
  }

  Iterable<String> _shallowFiles(String root, int maxDepth) sync* {
    final stack = <MapEntry<String, int>>[MapEntry(root, 0)];
    while (stack.isNotEmpty) {
      final cur = stack.removeLast();
      List<FileSystemEntity> ents;
      try {
        ents = Directory(cur.key).listSync(followLinks: false);
      } catch (_) {
        continue;
      }
      for (final ent in ents) {
        if (ent is File) {
          yield ent.path;
        } else if (ent is Directory && cur.value < maxDepth) {
          stack.add(MapEntry(ent.path, cur.value + 1));
        }
      }
    }
  }

  void _matchInstalls(List<ToolState> pending, List<_InstallEntry> installs) {
    if (pending.isEmpty || installs.isEmpty) return;

    final want = <String, List<ToolState>>{};
    for (final st in pending) {
      for (final e in st.item.exeNames) {
        want.putIfAbsent(e.toLowerCase(), () => []).add(st);
      }
    }
    if (want.isEmpty) return;

    final walked = <String>{};
    for (final e in installs) {
      final icon = e.iconPath;
      if (icon != null && icon.isNotEmpty) {
        final fn = p.basename(icon).toLowerCase();
        final bucket = want[fn];
        if (bucket != null && File(icon).existsSync()) {
          for (final st in bucket) {
            if (!st.found) {
              st.found = true;
              st.path = icon;
            }
          }
        }
      }

      final loc = e.location;
      if (loc == null || loc.isEmpty) continue;
      if (!Directory(loc).existsSync()) continue;
      if (!walked.add(loc)) continue;

      for (final kv in want.entries) {
        final direct = p.join(loc, kv.key);
        if (File(direct).existsSync()) {
          for (final st in kv.value) {
            if (!st.found) {
              st.found = true;
              st.path = direct;
            }
          }
        }
      }

      for (final f in _shallowFiles(loc, 3)) {
        final fn = p.basename(f).toLowerCase();
        final bucket = want[fn];
        if (bucket == null) continue;
        for (final st in bucket) {
          if (!st.found) {
            st.found = true;
            st.path = f;
          }
        }
      }
    }
  }

  // ---------------- 卸载注册表 ----------------

  Future<List<_InstallEntry>> _readInstalls() async {
    const script = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$list=@()
$paths=@(
  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
  'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
  'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
foreach($p in $paths){
  Get-ItemProperty -Path $p | ForEach-Object {
    if($_.InstallLocation -or $_.DisplayIcon){
      $list += [pscustomobject]@{ dn=[string]$_.DisplayName; loc=[string]$_.InstallLocation; icon=[string]$_.DisplayIcon }
    }
  }
}
ConvertTo-Json -InputObject @($list) -Depth 2 -Compress
''';
    final raw = await runPsJson(script);
    final entries = <_InstallEntry>[];
    void add(dynamic e) {
      if (e is! Map) return;
      entries.add(_InstallEntry(
        (e['dn'] ?? '').toString(),
        _cleanLocation(e['loc']?.toString()),
        _cleanIcon(e['icon']?.toString()),
      ));
    }

    if (raw is List) {
      for (final e in raw) {
        add(e);
      }
    } else if (raw is Map) {
      add(raw);
    }
    return entries;
  }

  static String? _cleanIcon(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    final c = s.lastIndexOf(',');
    if (c > 0) s = s.substring(0, c);
    s = s.trim().replaceAll('"', '');
    if (s.toLowerCase().endsWith('.exe') && File(s).existsSync()) return s;
    return null;
  }

  static String? _cleanLocation(String? raw) {
    if (raw == null) return null;
    var s = raw.trim().replaceAll('"', '');
    if (s.isEmpty) return null;
    if (s.toLowerCase().endsWith('.exe')) {
      try {
        s = p.dirname(s);
      } catch (_) {
        return null;
      }
    }
    return s;
  }
}
