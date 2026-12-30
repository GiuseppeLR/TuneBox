import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

/// 应用所在目录（TuneBox.exe 所在目录）。可用环境变量 TUNEBOX_APPDIR 覆盖（调试/测试用）。
String appDirPath() {
  final override = Platform.environment['TUNEBOX_APPDIR'];
  if (override != null && override.isNotEmpty) return override;
  return File(Platform.resolvedExecutable).parent.path;
}

/// 返回 System32 下系统程序的完整路径（存在时），避免 PATH 异常导致找不到。
String systemExe(String name) {
  final root = Platform.environment['SystemRoot'] ?? r'C:\Windows';
  final full = p.join(root, 'System32', name);
  if (File(full).existsSync()) return full;
  return name;
}

String powershellExe() {
  final root = Platform.environment['SystemRoot'] ?? r'C:\Windows';
  final full = p.join(root, 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe');
  if (File(full).existsSync()) return full;
  return 'powershell.exe';
}

/// PowerShell -EncodedCommand 需要 UTF-16LE 的 base64 文本。
String encodePsCommand(String script) {
  final bytes = <int>[];
  for (final cu in script.codeUnits) {
    bytes.add(cu & 0xFF);
    bytes.add((cu >> 8) & 0xFF);
  }
  return base64Encode(bytes);
}

String _decodeTolerant(List<int>? bytes) =>
    bytes == null ? '' : utf8.decode(bytes, allowMalformed: true);

Future<ProcessResult> runPsEncoded(String script,
    {Duration timeout = const Duration(seconds: 40)}) async {
  // 按字节读取再宽松解码：stderr 可能是 PowerShell 的 CLIXML 进度记录（含 GBK 中文），
  // 严格 UTF-8 解码会抛 FormatException，导致调用方（如文件选择框）无提示地失败。
  final r = await Process.run(
    powershellExe(),
    [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-EncodedCommand',
      encodePsCommand(script),
    ],
    stdoutEncoding: null,
    stderrEncoding: null,
  ).timeout(timeout);
  return ProcessResult(
    r.pid,
    r.exitCode,
    _decodeTolerant(r.stdout as List<int>?),
    _decodeTolerant(r.stderr as List<int>?),
  );
}

/// 运行 PowerShell 脚本并把 stdout 当作 JSON 解析；失败返回 null。
Future<dynamic> runPsJson(String script,
    {Duration timeout = const Duration(seconds: 40)}) async {
  try {
    final r = await runPsEncoded(script, timeout: timeout);
    final out = ((r.stdout ?? '') as String).trim();
    if (out.isEmpty) return null;
    return jsonDecode(out);
  } catch (_) {
    return null;
  }
}
