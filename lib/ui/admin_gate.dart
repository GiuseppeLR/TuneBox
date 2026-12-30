import 'dart:io';
import 'package:flutter/material.dart';
import '../native.dart';
import '../shell_ops.dart' show appDirPath;
import 'theme.dart';

class AdminGateApp extends StatelessWidget {
  const AdminGateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildDarkTheme(),
      home: const _AdminGatePage(),
    );
  }
}

class _AdminGatePage extends StatelessWidget {
  const _AdminGatePage();

  void _relaunch() {
    final ok = WinNative.shellExecute(
      'runas',
      Platform.resolvedExecutable,
      directory: appDirPath(),
    );
    if (ok) exit(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: PanelCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.admin_panel_settings_outlined, size: 56, color: kAccent),
                const SizedBox(height: 14),
                const Text('需要管理员权限',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                const Text(
                  '调机工具箱需要以管理员身份运行。\n'
                  '读取完整硬件信息、切换电源计划、清理待机内存、调整计时器分辨率等操作都需要管理员权限。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kSub, height: 1.7, fontSize: 13),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(
                      text: '以管理员身份重新启动',
                      primary: true,
                      icon: Icons.shield_outlined,
                      onPressed: _relaunch,
                    ),
                    const SizedBox(width: 10),
                    AppButton(text: '退出', onPressed: () => exit(0)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
