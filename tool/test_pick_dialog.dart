// ignore_for_file: avoid_print
import 'dart:convert';
import 'package:tunebox/ps.dart';

Future<void> main() async {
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
    print('EXIT=${r.exitCode}');
    print('OUT=$out');
    final m = RegExp(r'TBXBT64:([A-Za-z0-9+/=]+)').firstMatch(out);
    if (m != null) print('PATH=${utf8.decode(base64Decode(m.group(1)!))}');
    print('STDERR_LEN=${(r.stderr ?? '').toString().length}');
  } catch (e) {
    print('CATCH $e');
  }
}
