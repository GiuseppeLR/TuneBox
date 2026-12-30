// ignore_for_file: avoid_print
import 'package:tunebox/builtin.dart';
import 'package:tunebox/reg_ops.dart';
import 'package:tunebox/tweaks.dart';

Future<void> main() async {
  final specs = <RegSpec>[];
  for (final t in tweakDefs) {
    for (final d in t.defs) {
      final s = RegSpec(d.path, d.name);
      if (!specs.any((x) => x.key == s.key)) specs.add(s);
    }
  }
  final cur = await readRegValues(specs);
  print('read ${cur.length} registry values');
  for (final t in tweakDefs) {
    final on = tweakStateIsOn(t, cur);
    final vals = t.defs
        .map((d) => '${d.name}=${cur[RegSpec(d.path, d.name).key]}')
        .join(', ');
    print('${t.id}: on=$on [$vals]');
  }
  final ac = await findAntiCheatProcesses();
  print('anticheat: ${ac.map((p) => '${p.name}:${p.pid}').join(', ')}');
  final msi = await msiInfo();
  print('msi: ok=${msi.ok} gpu=${msi.gpu} state=${msi.state}');
  final pf = await pagefileManaged();
  print('pagefile: ok=${pf.ok} managed=${pf.managed}');
}
