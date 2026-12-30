// 为 v2.2.1 内置便携小工具补充目录条目（一次性脚本，可重复运行去重）。
import 'dart:convert';
import 'dart:io';

Map<String, dynamic> _entry(
  String id,
  String name,
  String category,
  String description,
  List<String> exeNames, {
  String url = '',
  bool needsAdmin = false,
}) {
  return {
    'id': id,
    'name': name,
    'category': category,
    'description': description,
    'exeNames': exeNames,
    'probePaths': <String>[],
    'wingetId': '',
    'wingetSource': '',
    'url': url,
    'needsAdmin': needsAdmin,
    'kind': 'tool',
    'command': '',
    'args': '',
  };
}

void main() {
  final f = File('assets/catalog.json');
  final list = (jsonDecode(f.readAsStringSync()) as List).cast<Map<String, dynamic>>();

  final newEntries = <Map<String, dynamic>>[
    _entry('coretemp', 'Core Temp', '硬件监控', 'CPU 温度 / 频率 / 功耗轻量监控（便携版）',
        ['coretemp64.exe', 'Core Temp x64.exe', 'CoreTemp.exe'],
        url: 'https://www.alcpu.com/CoreTemp/', needsAdmin: true),
    _entry('c2clatency', 'C2C Latency', '压测验证', 'L1 / L2 / L3 缓存延迟测试', ['c2clatency.exe']),
    _entry('superpi', 'Super PI', '压测验证', '经典单线程 π 计算性能测试', ['superpi.exe']),
    _entry('batteryinfoview', 'BatteryInfoView', '硬件监控', '笔记本电池健康 / 充放电信息',
        ['batteryinfoview.exe'], url: 'https://www.nirsoft.net/utils/battery_information_view.html'),
    _entry('desktopok', 'DesktopOK', '系统优化', '保存 / 恢复桌面图标布局', ['desktopok.exe'],
        url: 'https://www.softwareok.com/?seite=Freeware/DesktopOK'),
    _entry('keytweak', 'KeyTweak', '外设测试', '键盘按键重映射（改键）', ['keytweak.exe']),
    _entry('mousetester', 'MouseTester', '外设测试', '鼠标回报率 / 延迟测试', ['mousetester.exe']),
    _entry('mouserate', 'Mouse Rate Checker', '外设测试', '鼠标刷新率（Hz）查看', ['mouserate.exe']),
    _entry('h2testw', 'H2testw', '压测验证', 'U 盘 / 存储卡真实容量与读写速度检测', ['h2testw.exe'],
        url: 'https://www.heise.de/download/product/h2testw-50537'),
  ];

  for (final d in newEntries) {
    if (!list.any((e) => e['id'] == d['id'])) list.add(d);
  }
  for (final e in list) {
    if (e['id'] == 'bluescreenview') {
      final names = (e['exeNames'] as List).cast<String>().toList();
      if (!names.contains('BlueScreenViewx64.exe')) names.add('BlueScreenViewx64.exe');
      e['exeNames'] = names;
    }
  }

  f.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(list));
  stdout.writeln('catalog entries: ${list.length}');
}
