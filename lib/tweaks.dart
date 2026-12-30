import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'ps.dart';
import 'reg_ops.dart';

const _kHags = r'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers';
const _kDwm = r'HKLM:\SOFTWARE\Microsoft\Windows\Dwm';
const _kGameBar = r'HKCU:\SOFTWARE\Microsoft\GameBar';
const _kGameConfig = r'HKCU:\System\GameConfigStore';
const _kGameDvr = r'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR';
const _kDeviceGuard = r'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard';
const _kHvci = r'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity';
const _kMemMgmt = r'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management';
const _kSysProfile = r'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile';
const _kSticky = r'HKCU:\Control Panel\Accessibility\StickyKeys';
const _kFilterKeys = r'HKCU:\Control Panel\Accessibility\FilterKeys';
const _kToggleKeys = r'HKCU:\Control Panel\Accessibility\ToggleKeys';
const kLayersPath = r'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers';

class RegDef {
  final String path;
  final String name;
  final String type; // dword | string
  final dynamic onValue;
  final dynamic offValue;

  /// 值不存在时是否按「开启」对待（Windows 默认值未写入注册表的情况）。
  final bool onWhenMissing;

  const RegDef(this.path, this.name, this.type, this.onValue, this.offValue,
      {this.onWhenMissing = false});
}

class TweakDef {
  final String id;
  final String title;
  final String desc;
  final String onLabel;
  final String offLabel;
  final bool needsReboot;
  final List<RegDef> defs;
  final List<String>? bcdOn;
  final List<String>? bcdOff;

  const TweakDef({
    required this.id,
    required this.title,
    required this.desc,
    required this.onLabel,
    required this.offLabel,
    this.needsReboot = false,
    required this.defs,
    this.bcdOn,
    this.bcdOff,
  });
}

const tweakDefs = <TweakDef>[
  TweakDef(
    id: 'hags',
    title: 'HAGS 硬件加速 GPU 计划',
    desc: '开启后由 Windows 硬件调度 GPU；修改后需重启生效。',
    onLabel: '开启 HAGS',
    offLabel: '关闭 HAGS',
    needsReboot: true,
    defs: [RegDef(_kHags, 'HwSchMode', 'dword', 2, 1)],
  ),
  TweakDef(
    id: 'mpo',
    title: 'MPO 多平面叠加',
    desc: '部分显卡 + 显示器组合下禁用 MPO 可减少黑屏、闪屏、掉帧；修改后需重启或注销。',
    onLabel: '启用 MPO',
    offLabel: '禁用 MPO',
    needsReboot: true,
    defs: [RegDef(_kDwm, 'OverlayTestMode', 'dword', null, 5)],
  ),
  TweakDef(
    id: 'gamemode',
    title: 'Windows 游戏模式',
    desc: 'Windows 11 的自动游戏模式开关（AutoGameModeEnabled）。',
    onLabel: '开启',
    offLabel: '关闭',
    defs: [RegDef(_kGameBar, 'AutoGameModeEnabled', 'dword', 1, 0, onWhenMissing: true)],
  ),
  TweakDef(
    id: 'gamedvr',
    title: 'Game DVR / 后台录制',
    desc: '关闭 Xbox Game DVR 后台录制与历史捕获，减少后台资源占用。',
    onLabel: '开启录制',
    offLabel: '关闭录制',
    defs: [
      RegDef(_kGameConfig, 'GameDVR_Enabled', 'dword', 1, 0),
      RegDef(_kGameDvr, 'AppCaptureEnabled', 'dword', 1, 0),
      RegDef(_kGameDvr, 'HistoricalCaptureEnabled', 'dword', 1, 0),
    ],
  ),
  TweakDef(
    id: 'vbs',
    title: 'VBS / 内存完整性 (HVCI)',
    desc: '基于虚拟化的安全与内存完整性（安全换性能，篡改党慎用）。关闭需重启；文件会先备份原值。',
    onLabel: '开启 VBS',
    offLabel: '关闭 VBS',
    needsReboot: true,
    defs: [
      RegDef(_kDeviceGuard, 'EnableVirtualizationBasedSecurity', 'dword', 1, 0),
      RegDef(_kHvci, 'Enabled', 'dword', 1, 0),
    ],
    bcdOn: ['/set', 'hypervisorlaunchtype', 'auto'],
    bcdOff: ['/set', 'hypervisorlaunchtype', 'off'],
  ),
  TweakDef(
    id: 'memcompress',
    title: '内存压缩',
    desc: 'Windows 内存压缩（Memory Compression）。关闭后内存占用会变高，需重启生效。',
    onLabel: '开启压缩',
    offLabel: '关闭压缩',
    needsReboot: true,
    defs: [RegDef(_kMemMgmt, 'DisableMemoryCompression', 'dword', 0, 1, onWhenMissing: true)],
  ),
  TweakDef(
    id: 'netthrottle',
    title: '网络限流 / 系统响应预留',
    desc: '默认系统给后台预留 20% CPU 并限制多媒体网络节流；关闭限流给游戏更多资源。',
    onLabel: '默认（开启限流）',
    offLabel: '关闭限流',
    defs: [
      RegDef(_kSysProfile, 'SystemResponsiveness', 'dword', 20, 10, onWhenMissing: true),
      RegDef(_kSysProfile, 'NetworkThrottleIndex', 'dword', 10, -1, onWhenMissing: true),
    ],
  ),
  TweakDef(
    id: 'acchotkeys',
    title: '辅助功能快捷键',
    desc: '关闭粘滞键 / 筛选键 / 切换键的快捷键触发；重新登录后生效。',
    onLabel: '启用快捷键',
    offLabel: '关闭快捷键',
    defs: [
      RegDef(_kSticky, 'Flags', 'dword', 510, 506, onWhenMissing: true),
      RegDef(_kFilterKeys, 'Flags', 'dword', 126, 122, onWhenMissing: true),
      RegDef(_kToggleKeys, 'Flags', 'dword', 62, 58, onWhenMissing: true),
    ],
  ),
];

String _key(String path, String name) => '${path.toLowerCase()}|${name.toLowerCase()}';

bool _valueMatches(dynamic cur, dynamic expected) {
  if (expected == null) return cur == null;
  if (cur == null) return false;
  if (cur is num && expected is num) return cur.toInt() == expected.toInt();
  return cur.toString().toLowerCase() == expected.toString().toLowerCase();
}

/// 当前注册表值是否等于该 tweak 的「开启」状态。
bool tweakStateIsOn(TweakDef t, Map<String, dynamic> cur) {
  for (final d in t.defs) {
    final k = _key(d.path, d.name);
    final v = cur.containsKey(k) ? cur[k] : null;
    if (v == null && d.onWhenMissing && d.onValue != null) continue;
    if (!_valueMatches(v, d.onValue)) return false;
  }
  return true;
}

// ---------------- 原值备份 ----------------

class BackupEntry {
  final String path;
  final String name;
  final String type;
  final dynamic value;
  final bool existed;

  BackupEntry(this.path, this.name, this.type, this.value, this.existed);

  String get key => _key(path, name);

  Map<String, dynamic> toJson() =>
      {'path': path, 'name': name, 'type': type, 'value': value, 'existed': existed};

  factory BackupEntry.fromJson(Map<String, dynamic> j) => BackupEntry(
        j['path'].toString(),
        j['name'].toString(),
        (j['type'] ?? 'dword').toString(),
        j['value'],
        j['existed'] == true,
      );
}

class TweakBackup {
  static File file() => File(p.join(appDirPath(), 'data', 'tweaks-backup.json'));

  static List<BackupEntry> load() {
    try {
      final f = file();
      if (!f.existsSync()) return [];
      final raw = jsonDecode(f.readAsStringSync());
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => BackupEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static void save(List<BackupEntry> list) {
    try {
      final f = file();
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(jsonEncode(list.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  static bool has(String path, String name, List<BackupEntry> list) =>
      list.any((b) => b.key == _key(path, name));
}

Future<void> _backupIfNeeded(List<RegSpec> specs) async {
  final store = TweakBackup.load();
  final need = specs.where((s) => !TweakBackup.has(s.path, s.name, store)).toList();
  if (need.isEmpty) return;
  final cur = await readRegValues(need);
  for (final s in need) {
    final v = cur[s.key];
    store.add(BackupEntry(s.path, s.name, 'dword', v, v != null));
  }
  TweakBackup.save(store);
}

// ---------------- 应用 / 恢复 ----------------

Future<({bool ok, String message})> applyTweak(TweakDef t, bool on) async {
  await _backupIfNeeded(t.defs.map((d) => RegSpec(d.path, d.name)).toList());
  final writes = t.defs
      .map((d) => RegWrite(d.path, d.name, d.type, on ? d.onValue : d.offValue))
      .toList();
  final r = await writeReg(writes);
  if (!r.ok) return r;

  final bcd = on ? t.bcdOn : t.bcdOff;
  if (bcd != null && bcd.isNotEmpty) {
    try {
      final br = await Process.run(systemExe('bcdedit.exe'), bcd);
      if (br.exitCode != 0) {
        final msg = '${br.stderr ?? ''}'.trim();
        return (ok: false, message: 'bcdedit 失败：${msg.isEmpty ? br.exitCode : msg}');
      }
    } catch (e) {
      return (ok: false, message: 'bcdedit 失败：$e');
    }
  }
  return (ok: true, message: '');
}

/// 把备份的所有注册表值恢复原样（不存在的值会删除），并恢复 VBS 的 BCD 项。
Future<({bool ok, int done, int failed})> restoreAllTweaks() async {
  final store = TweakBackup.load();
  if (store.isEmpty) return (ok: true, done: 0, failed: 0);
  var done = 0, failed = 0;
  final remaining = <BackupEntry>[];
  var touchedDeviceGuard = false;
  for (final b in store) {
    if (b.path.toLowerCase().contains('deviceguard')) touchedDeviceGuard = true;
    bool okB = false;
    if (!b.existed) {
      final r = await writeReg([RegWrite(b.path, b.name, b.type, null)]);
      okB = r.ok;
    } else if (b.value is num) {
      final r = await writeReg([RegWrite(b.path, b.name, 'dword', (b.value as num).toInt())]);
      okB = r.ok;
    } else if (b.value is String) {
      final r = await writeReg([RegWrite(b.path, b.name, 'string', b.value)]);
      okB = r.ok;
    }
    if (okB) {
      done++;
    } else {
      failed++;
      remaining.add(b);
    }
  }
  if (touchedDeviceGuard) {
    try {
      await Process.run(systemExe('bcdedit.exe'), ['/set', 'hypervisorlaunchtype', 'auto']);
    } catch (_) {}
  }
  TweakBackup.save(remaining);
  return (ok: failed == 0, done: done, failed: failed);
}

/// 为指定 exe 在 AppCompatFlags\Layers 写入禁用全屏优化（FSO）标记。
Future<({bool ok, String message})> disableFsoForExe(String exePath) async {
  await _backupIfNeeded([RegSpec(kLayersPath, exePath)]);
  final cur = await readRegValues([RegSpec(kLayersPath, exePath)]);
  final old = cur[RegSpec(kLayersPath, exePath).key]?.toString() ?? '';
  if (old.toUpperCase().contains('DISABLEDXMAXIMIZEDWINDOWEDMODE')) {
    return (ok: true, message: '该程序已禁用全屏优化');
  }
  final newVal =
      old.isEmpty ? '~ DISABLEDXMAXIMIZEDWINDOWEDMODE' : '$old DISABLEDXMAXIMIZEDWINDOWEDMODE';
  final r = await writeReg([RegWrite(kLayersPath, exePath, 'string', newVal)]);
  return r.ok ? (ok: true, message: '') : r;
}

// ---------------- GPU MSI 模式 ----------------

Future<({bool ok, String gpu, String state})> msiInfo() async {
  const script = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$g=Get-CimInstance Win32_VideoController | Where-Object { $_.PNPDeviceID -like 'PCI\*' } | Select-Object -First 1
if($g){
  $p='HKLM:\SYSTEM\CurrentControlSet\Enum\' + $g.PNPDeviceID + '\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
  $v=$null
  if(Test-Path -LiteralPath $p){ $v=(Get-ItemProperty -Path $p -Name MSISupported -ErrorAction SilentlyContinue).MSISupported }
  [pscustomobject]@{ gpu=[string]$g.Name; value=$v; exists=[bool](Test-Path -LiteralPath $p) } | ConvertTo-Json -Compress
}
''';
  final raw = await runPsJson(script);
  if (raw is Map) {
    final v = raw['value'];
    final state = v == null
        ? (raw['exists'] == true ? '未显式设置（驱动默认）' : '该设备不支持/无此键')
        : (v.toString() == '1' ? '已启用 (1)' : '已禁用 (0)');
    return (ok: true, gpu: (raw['gpu'] ?? '').toString(), state: state);
  }
  return (ok: false, gpu: '', state: '读取失败');
}

Future<({bool ok, String message})> setMsi(bool enable) async {
  final val = enable ? '1' : '0';
  final script = '''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
\$ErrorActionPreference='Stop'
try {
  \$g=Get-CimInstance Win32_VideoController | Where-Object { \$_.PNPDeviceID -like 'PCI\\*' } | Select-Object -First 1
  if(-not \$g){ Write-Output 'ERR:未找到物理显卡'; exit }
  \$p='HKLM:\\SYSTEM\\CurrentControlSet\\Enum\\' + \$g.PNPDeviceID + '\\Device Parameters\\Interrupt Management\\MessageSignaledInterruptProperties'
  if(-not (Test-Path -LiteralPath \$p)){ Write-Output ('ERR:键不存在: ' + \$p); exit }
  New-ItemProperty -Path \$p -Name MSISupported -PropertyType DWord -Value $val -Force | Out-Null
  Write-Output 'OK'
} catch { Write-Output ('ERR:' + \$_.Exception.Message) }
''';
  try {
    final r = await runPsEncoded(script);
    final out = '${r.stdout ?? ''}'.trim();
    if (out == 'OK') return (ok: true, message: '');
    return (ok: false, message: out.isEmpty ? '${r.stderr ?? ''}'.trim() : out);
  } catch (e) {
    return (ok: false, message: '$e');
  }
}

// ---------------- 页面文件 ----------------

Future<({bool ok, bool managed})> pagefileManaged() async {
  const script = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$cs=Get-CimInstance Win32_ComputerSystem
[pscustomobject]@{ managed=[bool]$cs.AutomaticManagedPagefile } | ConvertTo-Json -Compress
''';
  final raw = await runPsJson(script);
  if (raw is Map) return (ok: true, managed: raw['managed'] == true);
  return (ok: false, managed: false);
}

Future<({bool ok, String message})> setPagefileManaged() async {
  const script = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='Stop'
try {
  $cs=Get-CimInstance Win32_ComputerSystem
  $cs | Set-CimInstance -Property @{ AutomaticManagedPagefile = $true }
  Write-Output 'OK'
} catch { Write-Output ('ERR:' + $_.Exception.Message) }
''';
  try {
    final r = await runPsEncoded(script);
    final out = '${r.stdout ?? ''}'.trim();
    if (out == 'OK') return (ok: true, message: '');
    return (ok: false, message: out.isEmpty ? '${r.stderr ?? ''}'.trim() : out);
  } catch (e) {
    return (ok: false, message: '$e');
  }
}
