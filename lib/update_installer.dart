import 'dart:async';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'ps.dart' show appDirPath, systemExe, powershellExe, runPsEncoded;
import 'update_check.dart';

/// 更新文件存放目录：exe 同级的 data/update
String updateDirPath() => p.join(appDirPath(), 'data', 'update');

class DownloadResult {
  final bool ok;
  final String error;

  const DownloadResult(this.ok, this.error);
}

Future<String> _sha256Of(String path) async {
  final q = path.replaceAll("'", "''");
  final r = await runPsEncoded(
      "[Console]::OutputEncoding=[System.Text.Encoding]::UTF8\n(Get-FileHash -LiteralPath '$q' -Algorithm SHA256).Hash");
  return ((r.stdout ?? '') as String).trim().toLowerCase();
}

/// 下载 Release 附件到 data\update，回调进度（received, total），并做 SHA-256 校验（GitHub digest 可用时）。
Future<DownloadResult> downloadReleaseAsset(
    UpdateAsset asset, void Function(int received, int total) onProgress) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  IOSink? sink;
  try {
    final dir = Directory(updateDirPath());
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final part = File(p.join(dir.path, '${asset.name}.part'));
    final target = File(p.join(dir.path, asset.name));
    if (part.existsSync()) part.deleteSync();
    final req = await client.getUrl(Uri.parse(asset.url));
    req.headers.set('User-Agent', 'TuneBox/$kAppVersion');
    final resp = await req.close();
    if (resp.statusCode != 200) {
      return DownloadResult(false, '下载失败：HTTP ${resp.statusCode}');
    }
    final total = resp.contentLength > 0 ? resp.contentLength : asset.size;
    sink = part.openWrite();
    var received = 0;
    await for (final chunk in resp) {
      sink.add(chunk);
      received += chunk.length;
      onProgress(received, total);
    }
    await sink.flush();
    await sink.close();
    sink = null;

    final dg = asset.digest.toLowerCase();
    if (dg.startsWith('sha256:')) {
      final expect = dg.substring(7).trim();
      final got = await _sha256Of(part.path);
      if (got != expect) {
        try {
          part.deleteSync();
        } catch (_) {}
        return const DownloadResult(false, '文件校验失败（SHA-256 不匹配），已删除下载文件');
      }
    }
    if (target.existsSync()) target.deleteSync();
    part.renameSync(target.path);
    return const DownloadResult(true, '');
  } catch (e) {
    return DownloadResult(false, '下载失败：$e');
  } finally {
    try {
      await sink?.close();
    } catch (_) {}
    client.close(force: true);
  }
}

/// 用系统 tar 把更新 zip 解压到 data\update\staging，返回包含 TuneBox.exe 的目录（失败返回 null）。
Future<String?> prepareUpdateStaging(String zipFileName) async {
  try {
    final zipPath = p.join(updateDirPath(), zipFileName);
    if (!File(zipPath).existsSync()) return null;
    final staging = Directory(p.join(updateDirPath(), 'staging'));
    if (staging.existsSync()) staging.deleteSync(recursive: true);
    staging.createSync(recursive: true);
    final r = await Process.run(systemExe('tar.exe'), ['-xf', zipPath, '-C', staging.path]);
    if (r.exitCode != 0) return null;
    if (File(p.join(staging.path, 'TuneBox.exe')).existsSync()) return staging.path;
    for (final e in staging.listSync()) {
      if (e is Directory && File(p.join(e.path, 'TuneBox.exe')).existsSync()) return e.path;
    }
    return null;
  } catch (_) {
    return null;
  }
}

/// 写入并启动「退出后覆盖并重启」的 PowerShell 更新助手（它会在本进程退出后覆盖安装并重新启动 TuneBox）。
Future<({bool ok, String error})> launchUpdateHelper(String stageDir) async {
  final exeDir = appDirPath();
  final script = File(p.join(updateDirPath(), 'apply_update.ps1'));
  const ps = r'''
param([int]$WaitPid, [string]$ExeDir, [string]$StageDir)
$ErrorActionPreference = 'Stop'
$log = Join-Path $ExeDir 'data\update\apply.log'
try { New-Item -ItemType Directory -Force -Path (Split-Path $log -Parent) | Out-Null } catch {}
try {
  $deadline = (Get-Date).AddSeconds(20)
  while ((Get-Date) -lt $deadline) {
    $p = Get-Process -Id $WaitPid -ErrorAction SilentlyContinue
    if (-not $p) { break }
    Start-Sleep -Milliseconds 250
  }
} catch {}
Start-Sleep -Milliseconds 700
try {
  foreach ($f in @('TuneBox.exe','flutter_windows.dll','native_assets.json')) {
    $src = Join-Path $StageDir $f
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $ExeDir $f) -Force }
  }
  $sd = Join-Path $StageDir 'data'
  $dd = Join-Path $ExeDir 'data'
  foreach ($f in @('app.so','icudtl.dat')) {
    $src = Join-Path $sd $f
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $dd $f) -Force }
  }
  $sa = Join-Path $sd 'flutter_assets'
  $da = Join-Path $dd 'flutter_assets'
  if (Test-Path -LiteralPath $sa) {
    & "$env:SystemRoot\System32\robocopy.exe" $sa $da /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
  }
  Remove-Item -LiteralPath (Join-Path $dd 'bundled_tools.zip') -Force -ErrorAction SilentlyContinue
  Set-Content -LiteralPath $log -Value ('OK ' + (Get-Date -Format s)) -Encoding UTF8
} catch {
  Set-Content -LiteralPath $log -Value ('ERR ' + $_.Exception.Message) -Encoding UTF8
}
Start-Process -FilePath (Join-Path $ExeDir 'TuneBox.exe') -ArgumentList '--updated' -WorkingDirectory $ExeDir
''';
  try {
    script.writeAsStringSync(ps);
    await Process.start(
      powershellExe(),
      [
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-WindowStyle',
        'Hidden',
        '-File',
        script.path,
        '-WaitPid',
        r'$pid',
        '-ExeDir',
        exeDir,
        '-StageDir',
        stageDir,
      ],
      mode: ProcessStartMode.detached,
    );
    return (ok: true, error: '');
  } catch (e) {
    return (ok: false, error: '启动更新助手失败：$e');
  }
}
