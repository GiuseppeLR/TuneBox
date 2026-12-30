import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'native.dart';
import 'ps.dart';
import 'system_probe.dart';

const planHigh = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c';
const planBalanced = '381b4222-f694-41f0-9685-ff5bb260df2e';
const planUltimate = 'e9a42b02-d5df-448d-aa00-03f14749eb61';

/// 切换电源计划；成功返回 null，失败返回错误说明。
Future<String?> setPowerPlan(String guid) async {
  try {
    final r = await Process.run(systemExe('powercfg.exe'), ['/setactive', guid]);
    if (r.exitCode == 0) return null;
    final err = (r.stderr ?? '').toString().trim();
    return err.isEmpty ? 'powercfg 退出码 ${r.exitCode}' : err;
  } catch (e) {
    return e.toString();
  }
}

Future<String> currentPowerPlan() => SystemProbe.currentPowerPlan();

String timerStatusText() {
  try {
    final t = WinNative.queryTimerResolution();
    if (t.status != 0 || t.currentMs <= 0) return '未知';
    return '当前 ${t.currentMs.toStringAsFixed(3)} ms（最小可请求 ${t.finestMs.toStringAsFixed(3)} ms）';
  } catch (_) {
    return '未知';
  }
}

String memoryStatusText() {
  try {
    final m = WinNative.memoryStatus();
    if (m.totalGb <= 0) return '未知';
    return '可用 ${m.availGb.toStringAsFixed(1)} GB / 共 ${m.totalGb.toStringAsFixed(1)} GB';
  } catch (_) {
    return '未知';
  }
}

class PingStats {
  final int sent;
  final int received;
  final List<int> rtts;
  final String log;

  PingStats({required this.sent, required this.received, required this.rtts, required this.log});

  double get lossPct => sent == 0 ? 0 : (sent - received) * 100.0 / sent;
  int get minMs => rtts.isEmpty ? 0 : rtts.reduce((a, b) => a < b ? a : b);
  int get maxMs => rtts.isEmpty ? 0 : rtts.reduce((a, b) => a > b ? a : b);
  double get avgMs => rtts.isEmpty ? 0 : rtts.reduce((a, b) => a + b) / rtts.length;
  double get jitterMs {
    if (rtts.length < 2) return 0;
    double j = 0;
    for (var i = 1; i < rtts.length; i++) {
      j += (rtts[i] - rtts[i - 1]).abs();
    }
    return j / (rtts.length - 1);
  }

  String get summary {
    if (rtts.isEmpty) return '收 0/$sent，全部失败（丢包 100%）';
    return '收 $received/$sent，丢包 ${lossPct.toStringAsFixed(0)}%  |  最小 $minMs ms  平均 '
        '${avgMs.toStringAsFixed(1)} ms  最大 $maxMs ms  抖动 ${jitterMs.toStringAsFixed(1)} ms';
  }
}

Future<PingStats> pingHost(String host, int count, {int timeoutMs = 1500}) async {
  final r = await Process.run(
    systemExe('ping.exe'),
    ['-n', '$count', '-w', '$timeoutMs', host],
    stdoutEncoding: systemEncoding,
    stderrEncoding: systemEncoding,
  );
  final out = ((r.stdout ?? '') as String).trim();
  final err = ((r.stderr ?? '') as String).trim();
  final rtts = <int>[];
  final re = RegExp(r'(?:time|时间|時間)\s*[=<]\s*(\d+)\s*ms', caseSensitive: false);
  for (final m in re.allMatches(out)) {
    final v = int.tryParse(m.group(1)!);
    if (v != null) rtts.add(v);
  }
  return PingStats(
    sent: count,
    received: rtts.length,
    rtts: rtts,
    log: out.isEmpty ? err : out,
  );
}

// ---------------- 进程管理 ----------------

class ProcInfo {
  final int pid;
  final String name;
  final double mb;

  ProcInfo(this.pid, this.name, this.mb);
}

Future<List<ProcInfo>> topProcesses({int count = 12}) async {
  var script = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$l=@(Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First COUNT | ForEach-Object { [pscustomobject]@{ id=$_.Id; name=$_.ProcessName; mb=[math]::Round($_.WorkingSet64/1MB,1) } })
ConvertTo-Json -InputObject $l -Compress
''';
  script = script.replaceAll('COUNT', '$count');
  final raw = await runPsJson(script);
  final list = <ProcInfo>[];

  void add(dynamic v) {
    if (v is! Map) return;
    final idv = v['id'];
    final mbv = v['mb'];
    final pid = idv is num ? idv.toInt() : int.tryParse('$idv') ?? 0;
    final mb = mbv is num ? mbv.toDouble() : double.tryParse('$mbv') ?? 0;
    list.add(ProcInfo(pid, (v['name'] ?? '').toString(), mb));
  }

  if (raw is List) {
    for (final v in raw) {
      add(v);
    }
  } else if (raw is Map) {
    add(raw);
  }
  return list;
}

/// 查找正在运行的反作弊相关进程（ACE、Vanguard、BattlEye、EAC、FACEIT 等）。
Future<List<ProcInfo>> findAntiCheatProcesses() async {
  const script = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$re='vgc|vgtray|ace-guard|ace-base|^ace|sguard|beservice|battleye|easyanticheat|eac_|faceit'
$l=@(Get-Process | Where-Object { $_.ProcessName -match $re } | ForEach-Object { [pscustomobject]@{ id=$_.Id; name=$_.ProcessName; mb=[math]::Round($_.WorkingSet64/1MB,1) } })
ConvertTo-Json -InputObject $l -Compress
''';
  final raw = await runPsJson(script);
  final list = <ProcInfo>[];

  void add(dynamic v) {
    if (v is! Map) return;
    final idv = v['id'];
    final mbv = v['mb'];
    final pid = idv is num ? idv.toInt() : int.tryParse('$idv') ?? 0;
    final mb = mbv is num ? mbv.toDouble() : double.tryParse('$mbv') ?? 0;
    list.add(ProcInfo(pid, (v['name'] ?? '').toString(), mb));
  }

  if (raw is List) {
    for (final v in raw) {
      add(v);
    }
  } else if (raw is Map) {
    add(raw);
  }
  return list;
}

Future<({bool ok, String message})> killProcess(int pid) async {
  try {
    final r = await Process.run(
      systemExe('taskkill.exe'),
      ['/PID', '$pid', '/F'],
      stdoutEncoding: systemEncoding,
      stderrEncoding: systemEncoding,
    );
    final out = '${r.stdout ?? ''}'.trim();
    final err = '${r.stderr ?? ''}'.trim();
    return (
      ok: r.exitCode == 0,
      message: out.isNotEmpty ? out : (err.isNotEmpty ? err : '退出码 ${r.exitCode}'),
    );
  } catch (e) {
    return (ok: false, message: '$e');
  }
}

// ---------------- 系统清理 / DNS 缓存 ----------------

Future<({bool ok, double freedMb, int deleted, int failed})> cleanTempFiles() async {
  const script = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$dirs=@($env:TEMP, (Join-Path $env:LOCALAPPDATA 'Temp'), (Join-Path $env:WINDIR 'Temp'))
$dirs=@($dirs | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique)
$cutoff=(Get-Date).AddDays(-1)
$freed=0; $deleted=0; $failed=0
foreach($d in $dirs){
  Get-ChildItem -LiteralPath $d -Recurse -Force -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt $cutoff } | ForEach-Object {
    $len=$_.Length
    try { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction Stop; $freed+=$len; $deleted++ } catch { $failed++ }
  }
}
[pscustomobject]@{ freedMb=[math]::Round($freed/1MB,1); deleted=$deleted; failed=$failed } | ConvertTo-Json -Compress
''';
  try {
    final raw = await runPsJson(script, timeout: const Duration(seconds: 120));
    if (raw is Map) {
      final fv = raw['freedMb'];
      final dv = raw['deleted'];
      final xv = raw['failed'];
      return (
        ok: true,
        freedMb: fv is num ? fv.toDouble() : double.tryParse('$fv') ?? 0,
        deleted: dv is num ? dv.toInt() : int.tryParse('$dv') ?? 0,
        failed: xv is num ? xv.toInt() : int.tryParse('$xv') ?? 0,
      );
    }
  } catch (_) {}
  return (ok: false, freedMb: 0.0, deleted: 0, failed: 0);
}

Future<({bool ok, String message})> flushDns() async {
  try {
    final r = await Process.run(
      systemExe('ipconfig.exe'),
      ['/flushdns'],
      stdoutEncoding: systemEncoding,
      stderrEncoding: systemEncoding,
    );
    final out = '${r.stdout ?? ''}'.trim();
    final err = '${r.stderr ?? ''}'.trim();
    final msg = out.isNotEmpty ? out : (err.isNotEmpty ? err : '退出码 ${r.exitCode}');
    return (ok: r.exitCode == 0, message: msg);
  } catch (e) {
    return (ok: false, message: '$e');
  }
}

// ---------------- 常用公共 DNS 测速 ----------------

class DnsResult {
  final String name;
  final String ip;
  final double avgMs;
  final int received;

  DnsResult(this.name, this.ip, this.avgMs, this.received);
}

Future<List<DnsResult>> pingDnsServers() async {
  const servers = [
    ('阿里 DNS', '223.5.5.5'),
    ('腾讯 DNS', '119.29.29.29'),
    ('百度 DNS', '180.76.76.76'),
    ('Cloudflare', '1.1.1.1'),
    ('Google', '8.8.8.8'),
  ];
  final results = await Future.wait(servers.map((s) async {
    try {
      final st = await pingHost(s.$2, 3, timeoutMs: 800);
      return DnsResult(s.$1, s.$2, st.avgMs, st.received);
    } catch (_) {
      return DnsResult(s.$1, s.$2, 0.0, 0);
    }
  }));
  results.sort((a, b) {
    if (a.received == 0 && b.received == 0) return 0;
    if (a.received == 0) return 1;
    if (b.received == 0) return -1;
    return a.avgMs.compareTo(b.avgMs);
  });
  return results;
}

/// 多线程 CPU 压力测试：每个逻辑核一个 Isolate 满载循环，到时自动退出。
class CpuStress {
  final List<Isolate> _workers = [];
  bool _running = false;

  bool get running => _running;
  int get threads => _workers.length;

  void start(int seconds) {
    stop();
    _running = true;
    final n = Platform.numberOfProcessors;
    for (var i = 0; i < n; i++) {
      Isolate.spawn(_stressWorker, seconds).then((iso) {
        if (!_running) {
          iso.kill(priority: Isolate.immediate);
        } else {
          _workers.add(iso);
        }
      }).catchError((_) {});
    }
  }

  void stop() {
    _running = false;
    for (final iso in _workers) {
      iso.kill(priority: Isolate.immediate);
    }
    _workers.clear();
  }
}

void _stressWorker(int seconds) {
  final sw = Stopwatch()..start();
  double x = 1.000001;
  double acc = 0.0;
  while (sw.elapsed.inSeconds < seconds) {
    for (var i = 0; i < 20000; i++) {
      x = x * 1.0000001 + 0.0000001;
      if (x > 1e100) x = 1.000001;
      acc += x;
    }
    if (acc < 0) acc = 0;
  }
}
