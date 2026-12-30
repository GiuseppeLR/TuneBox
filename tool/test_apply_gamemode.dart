// ignore_for_file: avoid_print
import 'package:tunebox/reg_ops.dart';
import 'package:tunebox/tweaks.dart';

Future<void> main() async {
  final t = tweakDefs.firstWhere((x) => x.id == 'gamemode');
  final spec = RegSpec(t.defs.first.path, t.defs.first.name);
  print('before: ${(await readRegValues([spec]))[spec.key]}');
  final r = await applyTweak(t, true);
  print('apply: ok=${r.ok} msg=${r.message}');
  print('after apply: ${(await readRegValues([spec]))[spec.key]}');
  final rs = await restoreAllTweaks();
  print('restore: done=${rs.done} failed=${rs.failed}');
  print('after restore: ${(await readRegValues([spec]))[spec.key]}');
  print('backup left: ${TweakBackup.load().length}');
}
