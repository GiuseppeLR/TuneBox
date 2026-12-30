// ignore_for_file: avoid_print
import 'package:tunebox/update_check.dart';

Future<void> main() async {
  print('current: $kAppVersion');
  final r = await checkForUpdates();
  print('ok=${r.ok} hasNew=${r.hasNew} latest=${r.latest} url=${r.url}');
  print('msg=${r.message}');
}
