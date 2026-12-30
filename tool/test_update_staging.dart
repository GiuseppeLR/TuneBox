// ignore_for_file: avoid_print
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:tunebox/update_installer.dart';

Future<void> main(List<String> args) async {
  final zipSrc = args.isNotEmpty ? args[0] : '';
  final appDir = args.length > 1 ? args[1] : '';
  final dir = Directory(p.join(appDir, 'data', 'update'));
  dir.createSync(recursive: true);
  final name = p.basename(zipSrc);
  File(zipSrc).copySync(p.join(dir.path, name));
  final stage = await prepareUpdateStaging(name);
  print('stage=$stage');
  if (stage != null) {
    print('hasExe=${File(p.join(stage, 'TuneBox.exe')).existsSync()}');
    print('hasDll=${File(p.join(stage, 'flutter_windows.dll')).existsSync()}');
    print('hasAppSo=${File(p.join(stage, 'data', 'app.so')).existsSync()}');
    print('hasAssetsZip=${File(p.join(stage, 'data', 'flutter_assets', 'assets', 'bundled_tools.zip')).existsSync()}');
  }
}
