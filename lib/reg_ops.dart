import 'ps.dart';

/// 注册表路径/值名到 PS 脚本字符串的转义（单引号）。
String _q(String s) => s.replaceAll("'", "''");

class RegSpec {
  final String path;
  final String name;

  const RegSpec(this.path, this.name);

  String get key => '${path.toLowerCase()}|${name.toLowerCase()}';
}

/// 一条注册表写入：value 为 null 表示删除该值；type 为 'dword' 或 'string'。
class RegWrite {
  final String path;
  final String name;
  final String type;
  final dynamic value;

  const RegWrite(this.path, this.name, this.type, this.value);

  String get key => '${path.toLowerCase()}|${name.toLowerCase()}';
}

/// 批量读取注册表值（不存在为 null）。
Future<Map<String, dynamic>> readRegValues(List<RegSpec> specs) async {
  if (specs.isEmpty) return {};
  final sb = StringBuffer();
  sb.writeln(r'[Console]::OutputEncoding=[System.Text.Encoding]::UTF8');
  sb.writeln(r'$ErrorActionPreference="SilentlyContinue"');
  sb.writeln(r'$r=@{}');
  for (final s in specs) {
    final p = _q(s.path);
    final n = _q(s.name);
    final k = _q(s.key);
    sb.writeln(
        "try { \$v = Get-ItemPropertyValue -Path '$p' -Name '$n' -ErrorAction Stop; \$r['$k'] = \$v } catch { \$r['$k'] = \$null }");
  }
  sb.writeln(r'ConvertTo-Json -InputObject $r -Depth 3 -Compress');
  final raw = await runPsJson(sb.toString());
  if (raw is Map) {
    final out = <String, dynamic>{};
    raw.forEach((k, v) => out[k.toString()] = v);
    return out;
  }
  return {};
}

/// 批量写注册表。返回 ok + 错误信息。
Future<({bool ok, String message})> writeReg(List<RegWrite> writes) async {
  if (writes.isEmpty) return (ok: true, message: '');
  final sb = StringBuffer();
  sb.writeln(r'[Console]::OutputEncoding=[System.Text.Encoding]::UTF8');
  sb.writeln(r'$ErrorActionPreference="Stop"');
  sb.writeln('try {');
  for (final w in writes) {
    final path = _q(w.path);
    final name = _q(w.name);
    if (w.value == null) {
      sb.writeln("  Remove-ItemProperty -Path '$path' -Name '$name' -ErrorAction SilentlyContinue");
    } else if (w.type == 'dword') {
      sb.writeln("  if (-not (Test-Path -LiteralPath '$path')) { New-Item -Path '$path' -Force | Out-Null }");
      sb.writeln("  New-ItemProperty -Path '$path' -Name '$name' -PropertyType DWord -Value ${w.value} -Force | Out-Null");
    } else {
      sb.writeln("  if (-not (Test-Path -LiteralPath '$path')) { New-Item -Path '$path' -Force | Out-Null }");
      sb.writeln("  New-ItemProperty -Path '$path' -Name '$name' -PropertyType String -Value '${_q(w.value.toString())}' -Force | Out-Null");
    }
  }
  sb.writeln("  Write-Output 'OK'");
  sb.writeln(r'} catch { Write-Output ("ERR:" + $_.Exception.Message) }');
  try {
    final r = await runPsEncoded(sb.toString());
    final out = '${r.stdout ?? ''}'.trim();
    if (out == 'OK') return (ok: true, message: '');
    final err = '${r.stderr ?? ''}'.trim();
    return (ok: false, message: out.isNotEmpty ? out : err);
  } catch (e) {
    return (ok: false, message: '$e');
  }
}
