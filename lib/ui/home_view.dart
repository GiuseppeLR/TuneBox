import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../builtin.dart';
import '../models.dart';
import '../native.dart';
import '../report.dart' show buildHtmlReport;
import '../shell_ops.dart';
import '../system_probe.dart';
import 'startup_dialog.dart';
import 'theme.dart';
import 'tools_view.dart' show launchTool;

/// 简单模式首页：给新手用的「一键」入口，把复杂功能收进专家模式。
class HomeView extends StatefulWidget {
  final String appDir;
  final List<ToolState> states;
  final bool expert;
  final ValueChanged<int> onGoTab;
  final VoidCallback onExpert;

  const HomeView({
    super.key,
    required this.appDir,
    required this.states,
    this.expert = false,
    required this.onGoTab,
    required this.onExpert,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  String _optStatus = '尚未优化。点一下「一键优化」即可。';
  bool _busy = false;

  static const _favIds = ['hwinfo', 'cpuz', 'gpuz', 'aida64', 'zentimings', 'crystaldiskinfo'];

  String _hex(int v) => '0x${(v & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase()}';

  Future<void> _applyOptimize() async {
    setState(() {
      _busy = true;
      _optStatus = '正在优化…';
    });
    final parts = <String>[];
    final err = await setPowerPlan(planHigh);
    parts.add(err == null ? '· 电源计划已切到「高性能」' : '· 电源计划切换失败：$err');
    final t = WinNative.setTimerResolution(true);
    parts.add(t.status >= 0 ? '· 计时精度已拉到 0.5 ms' : '· 计时器设置失败（${_hex(t.status)}）');
    final ps = WinNative.purgeStandbyList();
    parts.add(ps >= 0 ? '· 已清理待机内存' : '· 清理待机内存失败（${_hex(ps)}）');
    if (!mounted) return;
    setState(() {
      _busy = false;
      _optStatus = '优化完成：\n${parts.join('\n')}\n现在可以直接启动游戏了。';
    });
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final err = await setPowerPlan(planBalanced);
    final t = WinNative.setTimerResolution(false);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _optStatus = '已恢复默认：电源=平衡${err == null ? '' : '（失败 $err）'}，计时器已释放${t.status >= 0 ? '' : '（失败）'}。';
    });
  }

  Future<void> _report() async {
    showSnack(context, '正在生成诊断报告…');
    try {
      final s = await SystemProbe.collect();
      final startup = await SystemProbe.startupEntries();
      final html = buildHtmlReport(s, widget.states, startup);
      final dir = Directory(p.join(widget.appDir, 'reports'));
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final now = DateTime.now();
      String two(int v) => v.toString().padLeft(2, '0');
      final stamp =
          '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
      final f = File(p.join(dir.path, 'TuneBox_Report_$stamp.html'));
      f.writeAsStringSync(html, encoding: utf8);
      await copyToClipboard(f.path);
      WinNative.shellExecute('open', f.path);
      if (mounted) showSnack(context, '报告已生成并打开，路径已复制');
    } catch (e) {
      if (mounted) showSnack(context, '生成报告失败：$e');
    }
  }

  void _openStartup() {
    showDialog<void>(context: context, builder: (_) => const StartupDialog());
  }

  @override
  Widget build(BuildContext context) {
    final favs = <ToolState>[];
    for (final id in _favIds) {
      for (final st in widget.states) {
        if (st.item.id == id) {
          favs.add(st);
          break;
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heroCard(),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _tile(
                    Icons.monitor_heart_outlined,
                    '系统体检',
                    '看看电脑配置和当前内存占用，还能一键生成报告',
                    '去看看',
                    () => widget.onGoTab(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _tile(
                    Icons.list_alt_rounded,
                    '启动项管理',
                    '查看开机时会自动启动哪些程序',
                    '打开',
                    _openStartup,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _tile(
                    Icons.description_outlined,
                    '生成诊断报告',
                    '把硬件信息、工具状态和启动项整理成一份 HTML 报告',
                    '生成',
                    _report,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _tile(
                    Icons.apps_rounded,
                    '工具库',
                    '硬件监控 / 压测 / 帧率 / 系统工具，共 ${widget.states.length} 项',
                    '去挑工具',
                    () => widget.onGoTab(1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _favCard(favs),
          const SizedBox(height: 14),
          _expertCard(),
        ],
      ),
    );
  }

  Widget _heroCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF22345F), Color(0xFF1F232B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF31436B)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: kAccent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.rocket_launch_rounded, size: 34, color: kAccent),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('一键游戏优化',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                const Text(
                  '把电源切到高性能、系统计时精度拉到 0.5 ms、清掉待机内存，然后直接启动游戏。',
                  style: TextStyle(color: kSub, fontSize: 13),
                ),
                const SizedBox(height: 9),
                Text(
                  _optStatus,
                  style: const TextStyle(color: Color(0xFFB9C6DE), fontSize: 12.5, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(
                text: _busy ? '优化中…' : '一键优化',
                primary: true,
                icon: Icons.bolt_rounded,
                onPressed: _busy ? null : _applyOptimize,
              ),
              const SizedBox(height: 8),
              AppButton(text: '恢复默认', onPressed: _busy ? null : _restore),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String desc, String action, VoidCallback onTap) {
    return PanelCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: kAccent),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(desc, style: const TextStyle(color: kSub, fontSize: 12.5, height: 1.45)),
          ),
          const SizedBox(height: 10),
          AppButton(text: action, small: true, onPressed: onTap),
        ],
      ),
    );
  }

  Widget _favCard(List<ToolState> favs) {
    final found = favs.where((s) => s.found).toList();
    return PanelCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('常用工具', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const Spacer(),
              AppButton(text: '全部工具', small: true, onPressed: () => widget.onGoTab(1)),
            ],
          ),
          const SizedBox(height: 4),
          const Text('点一下直接启动；找不到的工具可以去工具库指定路径或内置下载。',
              style: TextStyle(color: kSub, fontSize: 12.5)),
          const SizedBox(height: 10),
          if (found.isEmpty)
            const Text('暂时没有找到常用工具，去「全部工具」里看看吧。',
                style: TextStyle(color: kSub, fontSize: 12.5))
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [for (final st in found) _favTile(st)],
            ),
        ],
      ),
    );
  }

  Widget _favTile(ToolState st) {
    return Container(
      width: 178,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: kPanelHi,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            st.item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(st.item.category, style: const TextStyle(color: Color(0xFF6B7688), fontSize: 11.5)),
          const SizedBox(height: 8),
          AppButton(
            text: st.item.needsAdmin ? '管理员启动' : '启动',
            small: true,
            primary: true,
            onPressed: () => launchTool(context, st, asAdmin: st.item.needsAdmin),
          ),
        ],
      ),
    );
  }

  Widget _expertCard() {
    if (widget.expert) {
      return PanelCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            const Icon(Icons.tune_rounded, size: 20, color: kOk),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('专家模式已开启', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  SizedBox(height: 3),
                  Text(
                    '顶部已显示「内置工具」和「进阶调优」两个页签：电源计划、计时器、DNS 测速、进程管理、CPU 烤机、注册表开关、反作弊进程限制都在里面。',
                    style: TextStyle(color: kSub, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppButton(text: '打开进阶调优', onPressed: () => widget.onGoTab(4)),
          ],
        ),
      );
    }
    return PanelCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          const Icon(Icons.tune_rounded, size: 20, color: kSub),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('高级功能', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                SizedBox(height: 3),
                Text(
                  '内置工具（电源计划、计时器、DNS 测速、进程管理、CPU 烤机）和进阶调优（注册表开关、反作弊进程限制等）。新手不用管。',
                  style: TextStyle(color: kSub, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppButton(text: '进入专家模式', onPressed: widget.onExpert),
        ],
      ),
    );
  }
}
