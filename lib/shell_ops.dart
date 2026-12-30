import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'ps.dart';

/// 应用所在目录（TuneBox.exe 所在目录）。
String appDirPath() => File(Platform.resolvedExecutable).parent.path;

/// 用 PowerShell 的 Set-Clipboard 写剪贴板（支持中文与任意路径）。
Future<void> copyToClipboard(String text) async {
  final b64 = base64Encode(utf8.encode(text));
  final script = "[Console]::OutputEncoding=[System.Text.Encoding]::UTF8; "
      "\$t=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('$b64')); Set-Clipboard -Value \$t";
  try {
    await runPsEncoded(script, timeout: const Duration(seconds: 15));
  } catch (_) {}
}

/// 用 WinForms 的 OpenFileDialog 选一个程序/脚本路径。
/// 结果通过 `TBXBT64:` + base64(UTF-8) 输出，避免控制台代码页导致中文路径乱码。
Future<({String? path, String error})> pickFileDialogResult() async {
  const script = r'''
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
$d = New-Object System.Windows.Forms.OpenFileDialog
$d.Title = '选择程序'
$d.Filter = '可执行文件与脚本|*.exe;*.bat;*.cmd;*.ps1|所有文件|*.*'
$d.CheckFileExists = $true
if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  Write-Output ('TBXBT64:' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($d.FileName)))
}
''';
  try {
    final r = await runPsEncoded(script, timeout: const Duration(minutes: 3));
    final out = ((r.stdout ?? '') as String).trim();
    final m = RegExp(r'TBXBT64:([A-Za-z0-9+/=]+)').firstMatch(out);
    if (m == null) {
      if (r.exitCode != 0) {
        final err = ((r.stderr ?? '') as String).trim();
        return (path: null, error: err.isEmpty ? 'PowerShell 退出码 ${r.exitCode}' : err);
      }
      return (path: null, error: ''); // 用户取消
    }
    return (path: utf8.decode(base64Decode(m.group(1)!)), error: '');
  } catch (e) {
    return (path: null, error: '$e');
  }
}

/// 兼容旧调用：返回选中的路径，取消或失败返回 null。
Future<String?> pickFileDialog() async => (await pickFileDialogResult()).path;

/// 定位 TuneBoxShell.exe（负责以中完整性在资源管理器中显示文件；提权时自动降级）。
Future<String> ensureShellHelper() async {
  final exeDir = appDirPath();
  final candidates = [
    p.join(exeDir, 'data', 'flutter_assets', 'assets', 'TuneBoxShell.exe'),
    p.join(exeDir, 'TuneBoxShell.exe'),
    p.join(exeDir, 'data', 'TuneBoxShell.exe'),
  ];
  for (final c in candidates) {
    if (File(c).existsSync()) return c;
  }
  final data = await rootBundle.load('assets/TuneBoxShell.exe');
  final out = File(p.join(exeDir, 'data', 'TuneBoxShell.exe'));
  out.parent.createSync(recursive: true);
  out.writeAsBytesSync(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  return out.path;
}

/// 在资源管理器中显示文件 / 打开文件夹。成功返回 true。
Future<bool> revealPath(String path, {bool folder = false}) async {
  try {
    final helper = await ensureShellHelper();
    final r = await Process.run(helper, [folder ? '--reveal-folder' : '--reveal-file', path]);
    return r.exitCode == 0;
  } catch (_) {
    return false;
  }
}

/// 通过系统保护创建还原点（当前进程已提权，可直接调用）。
Future<({bool ok, String message})> createRestorePoint() async {
  const script = r'''
$ErrorActionPreference='Stop'
try {
  Checkpoint-Computer -Description 'TuneBox pre-tuning checkpoint' -RestorePointType 'MODIFY_SETTINGS'
  Write-Output 'OK'
} catch {
  Write-Output ('FAIL:' + $_.Exception.Message)
}
''';
  try {
    final r = await runPsEncoded(script, timeout: const Duration(minutes: 2));
    final out = ((r.stdout ?? '') as String).trim();
    if (out.startsWith('OK')) return (ok: true, message: '还原点创建成功');
    final err = ((r.stderr ?? '') as String).trim();
    return (ok: false, message: out.isEmpty ? '创建失败：$err' : out);
  } catch (e) {
    return (ok: false, message: '创建失败：$e');
  }
}
