// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'package:tunebox/models.dart';
import 'package:tunebox/scanner.dart';

Future<void> main(List<String> args) async {
  final appDir = args.isNotEmpty ? args[0] : Directory.current.path;
  final raw = File('assets/catalog.json').readAsStringSync();
  final items = (jsonDecode(raw) as List)
      .map((e) => ToolItem.fromJson(Map<String, dynamic>.from(e)))
      .toList();
  final scanner = ToolScanner(appDir);
  final states = await scanner.scan(items);
  const ids = [
    'cpuz',
    'nvpi',
    'rufus',
    'bluescreenview',
    'coretemp',
    'c2clatency',
    'superpi',
    'batteryinfoview',
    'desktopok',
    'keytweak',
    'mousetester',
    'mouserate',
    'h2testw',
  ];
  for (final s in states) {
    if (ids.contains(s.item.id)) {
      print('${s.item.id}: found=${s.found} path=${s.path}');
    }
  }
}
