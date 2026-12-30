import 'dart:io';
import 'models.dart';
import 'native.dart';
import 'ps.dart';

const _snapshotScript = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$os=Get-CimInstance Win32_OperatingSystem
$cpu=Get-CimInstance Win32_Processor | Select-Object -First 1
$gpus=@(Get-CimInstance Win32_VideoController | ForEach-Object { [pscustomobject]@{ Name=$_.Name; DriverVersion=$_.DriverVersion } })
$board=Get-CimInstance Win32_BaseBoard | Select-Object -First 1
$bios=Get-CimInstance Win32_BIOS | Select-Object -First 1
$cs=Get-CimInstance Win32_ComputerSystem | Select-Object -First 1
$disks=@(Get-CimInstance Win32_DiskDrive | ForEach-Object { [pscustomobject]@{ Model=$_.Model; Size=$_.Size } })
$procs=@(Get-Process | Group-Object ProcessName | ForEach-Object { $sum=($_.Group | Measure-Object -Property WorkingSet64 -Sum).Sum; [pscustomobject]@{ name=$_.Name; mb=[math]::Round($sum/1MB,1) } } | Sort-Object mb -Descending | Select-Object -First 10)
$uptime=0
try { $uptime=[int64]((Get-Date)-$os.LastBootUpTime).TotalSeconds } catch {}
$res=[pscustomobject]@{
  os=[pscustomobject]@{ Caption=$os.Caption; BuildNumber=$os.BuildNumber; CSName=$os.CSName; TotalVisibleMemorySize=$os.TotalVisibleMemorySize; FreePhysicalMemory=$os.FreePhysicalMemory; UptimeSeconds=$uptime }
  cpu=[pscustomobject]@{ Name=$cpu.Name; NumberOfCores=$cpu.NumberOfCores; NumberOfLogicalProcessors=$cpu.NumberOfLogicalProcessors; MaxClockSpeed=$cpu.MaxClockSpeed }
  gpus=$gpus
  board=[pscustomobject]@{ Manufacturer=$board.Manufacturer; Product=$board.Product }
  bios=[pscustomobject]@{ SMBIOSBIOSVersion=$bios.SMBIOSBIOSVersion }
  cs=[pscustomobject]@{ Manufacturer=$cs.Manufacturer; Model=$cs.Model }
  disks=$disks
  procs=$procs
}
ConvertTo-Json -InputObject $res -Depth 5 -Compress
''';

const _startupScript = r'''
[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$items=@()
$defs=@(
 @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run','HKCU Run'),
 @('HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce','HKCU RunOnce'),
 @('HKLM:\Software\Microsoft\Windows\CurrentVersion\Run','HKLM Run'),
 @('HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce','HKLM RunOnce'),
 @('HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKLM Run (32)'),
 @('HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce','HKLM RunOnce (32)')
)
foreach($d in $defs){
  $props=Get-ItemProperty -Path $d[0]
  if($props){
    $props.PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' } | ForEach-Object {
      $items += [pscustomobject]@{ name=$_.Name; source=$d[1]; command=[string]$_.Value; isFolder=$false }
    }
  }
}
$folders=@([Environment]::GetFolderPath('Startup'),[Environment]::GetFolderPath('CommonStartup'))
$labels=@('用户启动文件夹','公共启动文件夹')
for($i=0;$i -lt $folders.Count;$i++){
  $f=$folders[$i]
  if($f -and (Test-Path -LiteralPath $f)){
    Get-ChildItem -LiteralPath $f -File | Where-Object { $_.Extension -ne '.ini' } | ForEach-Object {
      $items += [pscustomobject]@{ name=$_.Name; source=$labels[$i]; command=$_.FullName; isFolder=$true }
    }
  }
}
$items=@($items | Sort-Object name)
ConvertTo-Json -InputObject @($items) -Depth 3 -Compress
''';

Map<String, dynamic> _map(dynamic v) {
  if (v is Map) return Map<String, dynamic>.from(v);
  return <String, dynamic>{};
}

List<dynamic> _list(dynamic v) {
  if (v is List) return v;
  if (v == null) return const [];
  return [v];
}

String _str(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  final s = v.toString().trim();
  return s.isEmpty ? fallback : s;
}

double _num(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? 0;
}

bool _isVirtualGpu(String name) {
  final n = name.toLowerCase();
  return n.contains('virtual') ||
      n.contains('basic display') ||
      n.contains('remote') ||
      n.contains('indirect display') ||
      n.contains('parsec') ||
      n.contains('mirror driver');
}

String formatUptime(int seconds) {
  if (seconds <= 0) return '未知';
  final days = seconds ~/ 86400;
  final hours = (seconds % 86400) ~/ 3600;
  final mins = (seconds % 3600) ~/ 60;
  if (days > 0) return '$days 天 $hours 小时 $mins 分';
  if (hours > 0) return '$hours 小时 $mins 分';
  return '$mins 分 ${seconds % 60} 秒';
}

class SystemProbe {
  static Future<SystemSnapshot> collect() async {
    final s = SystemSnapshot();
    final json = await runPsJson(_snapshotScript);
    if (json is Map) {
      final os = _map(json['os']);
      s.osName = _str(os['Caption'], '未知');
      s.osBuild = _str(os['BuildNumber']);
      s.computerName = _str(os['CSName'], Platform.localHostname);
      s.ramTotalGb = _num(os['TotalVisibleMemorySize']) / 1048576.0;
      s.ramAvailGb = _num(os['FreePhysicalMemory']) / 1048576.0;
      s.uptimeSeconds = _num(os['UptimeSeconds']).toInt();

      final cpu = _map(json['cpu']);
      s.cpuName = _str(cpu['Name'], '未知');
      s.cpuCores =
          '${_num(cpu['NumberOfCores']).toInt()} 核 ${_num(cpu['NumberOfLogicalProcessors']).toInt()} 线程';
      s.cpuMaxClock = _num(cpu['MaxClockSpeed']).toInt().toString();

      final gpus = _list(json['gpus']).map(_map).where((m) => _str(m['Name']).isNotEmpty).toList();
      if (gpus.isNotEmpty) {
        var primary = 0;
        for (var i = 0; i < gpus.length; i++) {
          if (!_isVirtualGpu(_str(gpus[i]['Name']))) {
            primary = i;
            break;
          }
        }
        final names = <String>[_str(gpus[primary]['Name'])];
        for (var i = 0; i < gpus.length; i++) {
          if (i != primary) names.add(_str(gpus[i]['Name']));
        }
        s.gpuName = names.join(' / ');
        s.gpuDriver = _str(gpus[primary]['DriverVersion']);
      }

      final board = _map(json['board']);
      s.motherboard = '${_str(board['Manufacturer'])} ${_str(board['Product'])}'.trim();
      if (s.motherboard.isEmpty) s.motherboard = '未知';

      s.bios = _str(_map(json['bios'])['SMBIOSBIOSVersion']);
      final cs = _map(json['cs']);
      s.model = '${_str(cs['Manufacturer'])} ${_str(cs['Model'])}'.trim();

      for (final d in _list(json['disks']).map(_map)) {
        final model = _str(d['Model']);
        final size = _num(d['Size']);
        if (model.isEmpty) continue;
        if (size > 0) {
          s.disks.add('$model   ${(size / 1073741824.0).toStringAsFixed(1)} GB');
        } else {
          s.disks.add(model);
        }
      }

      for (final p in _list(json['procs']).map(_map)) {
        final name = _str(p['name']);
        if (name.isEmpty) continue;
        s.processes.add(ProcessUsage(name, _num(p['mb'])));
      }
    }

    s.powerPlan = await currentPowerPlan();

    final t = WinNative.queryTimerResolution();
    if (t.status == 0 && t.currentMs > 0) {
      s.timerCurrentMs = t.currentMs.toStringAsFixed(3);
      s.timerFinestMs = t.finestMs.toStringAsFixed(3);
    }
    return s;
  }

  static Future<String> currentPowerPlan() async {
    try {
      final r = await Process.run(systemExe('powercfg.exe'), ['/getactivescheme']);
      final out = (r.stdout ?? '').toString();
      final m = RegExp(
        r'([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})\s*\((.*?)\)',
      ).firstMatch(out);
      if (m != null) {
        final name = m.group(2)!.trim();
        final guid = m.group(1)!;
        return '$name  [${guid.substring(0, 8)}…]';
      }
      final t = out.trim();
      return t.isEmpty ? '未知' : t;
    } catch (_) {
      return '未知';
    }
  }

  static Future<List<StartupEntry>> startupEntries() async {
    final raw = await runPsJson(_startupScript);
    final list = <StartupEntry>[];
    void add(dynamic v) {
      if (v is Map) list.add(StartupEntry.fromJson(Map<String, dynamic>.from(v)));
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
}
