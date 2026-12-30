import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../models.dart';
import '../native.dart';
import '../report.dart' show buildHtmlReport;
import '../shell_ops.dart';
import '../system_probe.dart';
import 'startup_dialog.dart';
import 'theme.dart';

class SystemView extends StatefulWidget {
  final String appDir;
  final List<ToolState> states;

  SystemView({super.key, required this.appDir, required this.states});

  @override
  State<SystemView> createState() => _SystemViewState();
}

class _SystemViewState extends State<SystemView> {
  SystemSnapshot? _snap;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final s = await SystemProbe.collect();
      if (!mounted) return;
      setState(() {
        _snap = s;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _generateReport() async {
    showSnack(context, '正在生成 HTML 报告…');
    try {
      final s = _snap ?? await SystemProbe.collect();
      final startup = await SystemProbe.startupEntries();
      final html = buildHtmlReport(s, widget.states, startup);
      final dir = Directory(p.join(widget.appDir, 'reports'));
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final now = DateTime.now();
      String two(int v) => v.toString().padLeft(2, '0');
      final stamp = '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
      final f = File(p.join(dir.path, 'TuneBox_Report_$stamp.html'));
      f.writeAsStringSync(html, encoding: utf8);
      await copyToClipboard(f.path);
      if (!mounted) return;
      setState(() => _snap = s);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('HTML 报告已生成'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(f.path, style: TextStyle(color: kSub, fontSize: 12.5)),
              SizedBox(height: 8),
              Text('路径已复制到剪贴板。', style: TextStyle(color: kSub, fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                revealPath(f.path);
              },
              child: Text('在文件夹中显示'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                WinNative.shellExecute('open', f.path);
              },
              child: Text('用浏览器打开'),
            ),
            FilledButton(onPressed: () => Navigator.pop(ctx), child: Text('关闭')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) showSnack(context, '生成报告失败：$e');
    }
  }

  Future<void> _restorePoint() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('创建系统还原点'),
        content: Text('将调用 Windows 系统保护创建还原点。\n\n提示：需先为系统盘开启「系统保护」，否则会失败；\n路径：系统属性 → 系统保护 → 配置 → 启用系统保护。\n\n继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('取消', style: TextStyle(color: kSub)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('继续')),
        ],
      ),
    );
    if (ok != true) return;
    final r = await createRestorePoint();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(r.ok ? '还原点创建成功' : '还原点创建失败'),
        content: Text(r.message),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text('关闭'))],
      ),
    );
  }

  Future<void> _openReportsDir() async {
    final dir = p.join(widget.appDir, 'reports');
    try {
      Directory(dir).createSync(recursive: true);
    } catch (_) {}
    final ok = await revealPath(dir, folder: true);
    if (!ok) {
      await copyToClipboard(dir);
      if (mounted) showSnack(context, '未能打开资源管理器，路径已复制：$dir');
    }
  }

  void _showStartup() {
    showDialog<void>(context: context, builder: (_) => StartupDialog());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppButton(
                    text: '刷新信息',
                    primary: true,
                    icon: Icons.refresh_rounded,
                    onPressed: _loading ? null : _refresh,
                  ),
                  AppButton(text: '生成 HTML 报告', icon: Icons.description_outlined, onPressed: _generateReport),
                  AppButton(text: '创建还原点', icon: Icons.restore_rounded, onPressed: _restorePoint),
                  AppButton(text: '查看启动项', icon: Icons.list_alt_rounded, onPressed: _showStartup),
                  AppButton(text: '打开报告目录', icon: Icons.folder_outlined, onPressed: _openReportsDir),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading && _snap == null
              ? Center(child: CircularProgressIndicator(strokeWidth: 2.5))
              : (_snap == null
                  ? Center(child: Text('采集失败。', style: TextStyle(color: kSub)))
                  : _buildBody(_snap!)),
        ),
      ],
    );
  }

  Widget _buildBody(SystemSnapshot s) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 18),
      children: [
        _statsGrid(s),
        SizedBox(height: 12),
        _hardwareCard(s),
        SizedBox(height: 12),
        _processCard(s),
      ],
    );
  }

  Widget _statsGrid(SystemSnapshot s) {
    return LayoutBuilder(
      builder: (context, c) {
        final cardW = ((c.maxWidth - 24) / 3).clamp(200.0, 500.0);
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: cardW,
              child: _statCard('操作系统', s.osName, s.osBuild.isEmpty ? '' : 'Build ${s.osBuild}'),
            ),
            SizedBox(
              width: cardW,
              child: _statCard('处理器', s.cpuName, '${s.cpuCores} · ${s.cpuMaxClock} MHz'),
            ),
            SizedBox(
              width: cardW,
              child: _statCard('显卡', s.gpuName, s.gpuDriver.isEmpty ? '' : '驱动 ${s.gpuDriver}'),
            ),
            SizedBox(
              width: cardW,
              child: _statCard('内存', '可用 ${s.ramAvailGb.toStringAsFixed(1)} GB',
                  '共 ${s.ramTotalGb.toStringAsFixed(1)} GB'),
            ),
            SizedBox(
              width: cardW,
              child: _statCard(
                '计时器分辨率',
                s.timerCurrentMs.isEmpty ? '未知' : '${s.timerCurrentMs} ms',
                s.timerFinestMs.isEmpty ? '' : '最小可请求 ${s.timerFinestMs} ms',
              ),
            ),
            SizedBox(
              width: cardW,
              child: _statCard('电源计划', s.powerPlan, '运行时间 ${formatUptime(s.uptimeSeconds)}'),
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(String k, String v, String sub) {
    return PanelCard(
      padding: EdgeInsets.fromLTRB(14, 11, 14, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: TextStyle(color: kFaint, fontSize: 11.5, letterSpacing: 0.4)),
          SizedBox(height: 3),
          Text(
            v,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.35),
          ),
          if (sub.isNotEmpty) ...[
            SizedBox(height: 2),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: kFaint, fontSize: 11.5),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    if (v.isEmpty) return SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(k, style: TextStyle(color: kFaint, fontSize: 12.5)),
          ),
          Expanded(child: Text(v, style: TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _hardwareCard(SystemSnapshot s) {
    final timer = '${s.timerCurrentMs.isEmpty ? '未知' : '当前 ${s.timerCurrentMs} ms'}'
        '${s.timerFinestMs.isEmpty ? '' : ' · 最小可请求 ${s.timerFinestMs} ms'}';
    return PanelCard(
      padding: EdgeInsets.fromLTRB(16, 13, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('系统与硬件', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          _kv('主机名', s.computerName),
          _kv('主板', s.motherboard),
          _kv('BIOS', s.bios),
          _kv('机型', s.model),
          _kv('显卡驱动', s.gpuDriver),
          _kv('硬盘', s.disks.join('\n')),
          _kv('运行时间', formatUptime(s.uptimeSeconds)),
          _kv('电源计划', s.powerPlan),
          _kv('计时器', timer),
        ],
      ),
    );
  }

  Widget _processCard(SystemSnapshot s) {
    final totalMb = s.ramTotalGb * 1024.0;
    return PanelCard(
      padding: EdgeInsets.fromLTRB(16, 13, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('内存占用 Top ${s.processes.length}',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          if (s.processes.isEmpty)
            Text('（无数据）', style: TextStyle(color: kSub, fontSize: 12.5))
          else
            for (var i = 0; i < s.processes.length; i++)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text('${i + 1}',
                          style: TextStyle(color: kFaint, fontSize: 12)),
                    ),
                    SizedBox(
                      width: 190,
                      child: Text(
                        s.processes[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: totalMb > 0
                              ? (s.processes[i].mb / totalMb).clamp(0.0, 1.0)
                              : 0,
                          minHeight: 7,
                          backgroundColor: kBtnBg,
                          valueColor: AlwaysStoppedAnimation(kAccent),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 84,
                      child: Text(
                        '${s.processes[i].mb.toStringAsFixed(1)} MB',
                        textAlign: TextAlign.right,
                        style: TextStyle(color: kSub, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
