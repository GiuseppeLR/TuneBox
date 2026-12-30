import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../builtin.dart';
import '../native.dart';
import 'theme.dart';

String _hex(int v) => '0x${(v & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase()}';

class BuiltinView extends StatefulWidget {
  const BuiltinView({super.key});

  @override
  State<BuiltinView> createState() => _BuiltinViewState();
}

class _BuiltinViewState extends State<BuiltinView> {
  String _power = '—';
  String _timer = '—';
  String _mem = '—';
  String _gameStatus = '尚未应用。';

  final TextEditingController _host = TextEditingController(text: '223.5.5.5');
  int _pingCount = 20;
  bool _pinging = false;
  String _pingSummary = '尚未测试。';
  String _pingLog = '';

  int _cpuSecs = 60;
  bool _cpuRunning = false;
  double _cpuProgress = 0;
  String _cpuStatus = '空闲。内置烤机只做满载验证，不做错误检测；深度稳定性请配合 OCCT / Prime95。';
  final CpuStress _stress = CpuStress();
  Timer? _cpuTimer;

  // 系统清理 / DNS
  String _cleanStatus = '';
  bool _cleaning = false;

  // 鼠标加速
  bool _mouseAccelOn = false;
  bool _mouseKnown = false;
  List<int> _mouseOrig = const [6, 10, 1];
  String _mouseStatus = '读取中…';

  // 进程管理
  List<ProcInfo> _procs = [];
  bool _procsLoading = false;

  // DNS 测速
  List<DnsResult> _dnsList = [];
  bool _dnsTesting = false;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
    _loadProcs();
    _loadMouse();
  }

  @override
  void dispose() {
    _cpuTimer?.cancel();
    _stress.stop();
    _host.dispose();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    final p = await currentPowerPlan();
    if (!mounted) return;
    setState(() {
      _power = p;
      _timer = timerStatusText();
      _mem = memoryStatusText();
    });
  }

  // ---------------- 鼠标加速 ----------------

  void _loadMouse() {
    final r = WinNative.getMouseParams();
    if (!mounted) return;
    if (r.ok) {
      setState(() {
        if (r.acceleration != 0) {
          _mouseOrig = [r.threshold1, r.threshold2, r.acceleration];
        } else if (_mouseOrig[2] == 0) {
          _mouseOrig = [6, 10, 1];
        }
        _mouseAccelOn = r.acceleration != 0;
        _mouseKnown = true;
        _mouseStatus = _mouseAccelOn
            ? '当前：鼠标加速已开启（阈值 ${r.threshold1}/${r.threshold2}，加速 ${r.acceleration}）'
            : '当前：鼠标加速已关闭';
      });
    } else {
      setState(() => _mouseStatus = '读取鼠标参数失败');
    }
  }

  Future<void> _setMouseAccel(bool enabled) async {
    final ok = enabled
        ? WinNative.setMouseParams(
            _mouseOrig[0] > 0 ? _mouseOrig[0] : 6,
            _mouseOrig[1] > 0 ? _mouseOrig[1] : 10,
            1,
          )
        : WinNative.setMouseParams(0, 0, 0);
    _loadMouse();
    if (!ok) _errorDialog('设置鼠标加速失败', 'SystemParametersInfo 调用失败');
  }

  // ---------------- 进程管理 ----------------

  Future<void> _loadProcs() async {
    setState(() => _procsLoading = true);
    final l = await topProcesses(count: 12);
    if (!mounted) return;
    setState(() {
      _procs = l;
      _procsLoading = false;
    });
  }

  Future<void> _endProc(ProcInfo p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('结束进程'),
        content: Text('确定结束 ${p.name}（PID ${p.pid}，${p.mb.toStringAsFixed(1)} MB）？\n未保存的数据可能丢失。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消', style: TextStyle(color: kSub)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('结束进程')),
        ],
      ),
    );
    if (ok != true) return;
    final r = await killProcess(p.pid);
    if (mounted) _errorDialog(r.ok ? '已结束进程' : '结束进程失败', r.message);
    await _loadProcs();
  }

  // ---------------- 清理临时文件 / 刷新 DNS ----------------

  Future<void> _cleanTemp() async {
    setState(() {
      _cleaning = true;
      _cleanStatus = '正在清理临时文件…';
    });
    final r = await cleanTempFiles();
    if (!mounted) return;
    setState(() {
      _cleaning = false;
      _cleanStatus = r.ok
          ? '已删除 ${r.deleted} 个临时文件（跳过 ${r.failed} 个占用/无权限），释放 ${r.freedMb.toStringAsFixed(1)} MB'
          : '清理临时文件失败';
    });
  }

  Future<void> _doFlushDns() async {
    final r = await flushDns();
    if (!mounted) return;
    setState(() => _cleanStatus = r.ok ? 'DNS 缓存已刷新\n${r.message}' : '刷新 DNS 失败：${r.message}');
  }

  // ---------------- DNS 测速 ----------------

  Future<void> _doDnsTest() async {
    setState(() {
      _dnsTesting = true;
      _dnsList = [];
    });
    final l = await pingDnsServers();
    if (!mounted) return;
    setState(() {
      _dnsTesting = false;
      _dnsList = l;
    });
  }

  void _errorDialog(String title, String content) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭'))],
      ),
    );
  }

  Future<void> _applyGame() async {
    final sb = StringBuffer();
    final err = await setPowerPlan(planHigh);
    sb.write(err == null ? '电源：高性能 ✓   ' : '电源：失败（$err）   ');
    final t = WinNative.setTimerResolution(true);
    sb.write(t.status >= 0 ? '计时器：0.5 ms ✓   ' : '计时器：失败（${_hex(t.status)}）   ');
    final ps = WinNative.purgeStandbyList();
    sb.write(ps >= 0 ? '待机内存：已清理 ✓' : '待机内存：失败（${_hex(ps)}）');
    if (!mounted) return;
    setState(() => _gameStatus = sb.toString());
    await _refreshStatus();
  }

  Future<void> _restore() async {
    final err = await setPowerPlan(planBalanced);
    final t = WinNative.setTimerResolution(false);
    if (!mounted) return;
    setState(() {
      _gameStatus = '已恢复：电源=平衡（${err == null ? '✓' : '失败 $err'}），'
          '计时器请求已释放（${t.status >= 0 ? '✓' : '失败 ${_hex(t.status)}'}），'
          '当前 ${timerStatusText()}。待机内存清理无需恢复。';
    });
    await _refreshStatus();
  }

  Future<void> _switchPlan(String guid, String name) async {
    final err = await setPowerPlan(guid);
    await _refreshStatus();
    if (err != null) {
      _errorDialog(
        '切换到「$name」失败',
        '$err\n\n提示：「卓越性能」默认隐藏，可先在管理员终端执行：\npowercfg -duplicatescheme $planUltimate',
      );
    }
  }

  Future<void> _toggleTimer(bool enable) async {
    final t = WinNative.setTimerResolution(enable);
    await _refreshStatus();
    if (t.status < 0) {
      _errorDialog(enable ? '设置计时器分辨率失败' : '恢复计时器失败', 'NTSTATUS ${_hex(t.status)}');
    }
  }

  Future<void> _purge() async {
    final st = WinNative.purgeStandbyList();
    await _refreshStatus();
    if (st < 0) {
      _errorDialog('清理待机内存失败', 'NTSTATUS ${_hex(st)}\n（需要管理员权限；部分系统策略会禁止该操作）');
    }
  }

  Future<void> _startPing() async {
    final host = _host.text.trim();
    if (host.isEmpty) return;
    setState(() {
      _pinging = true;
      _pingSummary = '测试中…';
      _pingLog = '';
    });
    try {
      final st = await pingHost(host, _pingCount);
      if (!mounted) return;
      setState(() {
        _pinging = false;
        _pingSummary = st.summary;
        _pingLog = st.log;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pinging = false;
        _pingSummary = '失败：$e';
      });
    }
  }

  void _startCpu() {
    _stress.start(_cpuSecs);
    final start = DateTime.now();
    _cpuTimer?.cancel();
    setState(() {
      _cpuRunning = true;
      _cpuProgress = 0;
      _cpuStatus = '运行中：0 / $_cpuSecs 秒（${Platform.numberOfProcessors} 线程满载）…';
    });
    _cpuTimer = Timer.periodic(const Duration(milliseconds: 250), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final elapsed = DateTime.now().difference(start).inMilliseconds / 1000.0;
      if (elapsed >= _cpuSecs) {
        t.cancel();
        setState(() {
          _cpuRunning = false;
          _cpuProgress = 1;
          _cpuStatus = '完成：已满载 $_cpuSecs 秒 × ${Platform.numberOfProcessors} 线程。'
              '若期间黑屏 / 重启 / 报错，说明超频或降压不稳。';
        });
      } else {
        setState(() {
          _cpuProgress = (elapsed / _cpuSecs).clamp(0.0, 1.0);
          _cpuStatus = '运行中：${elapsed.toInt()} / $_cpuSecs 秒（${Platform.numberOfProcessors} 线程满载）…';
        });
      }
    });
  }

  void _stopCpu() {
    _stress.stop();
    _cpuTimer?.cancel();
    setState(() {
      _cpuRunning = false;
      _cpuStatus = '已手动停止。';
    });
  }

  Widget _drop<T>(T value, List<T> items, String Function(T) label, ValueChanged<T> onChanged) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: kInput,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          dropdownColor: kPanel,
          icon: const Icon(Icons.expand_more, color: kSub, size: 18),
          style: const TextStyle(color: kText, fontSize: 13, fontFamily: 'Microsoft YaHei UI'),
          items: [
            for (final it in items)
              DropdownMenuItem<T>(
                value: it,
                child: Text(label(it), style: const TextStyle(color: kText, fontSize: 13)),
              ),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _gameCard(),
          const SizedBox(height: 12),
          _microCard(),
          const SizedBox(height: 12),
          _mouseCard(),
          const SizedBox(height: 12),
          _dnsCard(),
          const SizedBox(height: 12),
          _cleanCard(),
          const SizedBox(height: 12),
          _procCard(),
          const SizedBox(height: 12),
          _pingCard(),
          const SizedBox(height: 12),
          _cpuCard(),
        ],
      ),
    );
  }

  Widget _gameCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('一键游戏优化', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            '高性能电源计划 + 计时器分辨率 0.5 ms + 清理待机内存。可一键应用，也可单项调整或恢复。',
            style: TextStyle(color: kSub, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(text: '应用游戏优化', primary: true, icon: Icons.bolt_rounded, onPressed: _applyGame),
              AppButton(text: '恢复默认设置', onPressed: _restore),
            ],
          ),
          const SizedBox(height: 8),
          Text(_gameStatus, style: const TextStyle(color: kSub, fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _microRow(String label, List<Widget> buttons, String status) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: kSub, fontSize: 12.5)),
          ),
          for (final b in buttons) ...[b, const SizedBox(width: 8)],
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _microCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('系统微调：电源计划 / 计时器 / 待机内存',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          _microRow('电源计划', [
            AppButton(text: '高性能', small: true, onPressed: () => _switchPlan(planHigh, '高性能')),
            AppButton(text: '平衡', small: true, onPressed: () => _switchPlan(planBalanced, '平衡')),
            AppButton(text: '卓越性能', small: true, onPressed: () => _switchPlan(planUltimate, '卓越性能')),
          ], _power),
          _microRow('计时器分辨率', [
            AppButton(text: '设为 0.5 ms', small: true, onPressed: () => _toggleTimer(true)),
            AppButton(text: '恢复计时器', small: true, onPressed: () => _toggleTimer(false)),
          ], _timer),
          _microRow('待机内存', [
            AppButton(text: '清理待机内存', small: true, onPressed: _purge),
          ], _mem),
        ],
      ),
    );
  }

  Widget _mouseCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('鼠标加速（FPS 优化）', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('关闭 Windows「提高指针精确度」，让鼠标位移与准星更线性；可随时重新开启。',
              style: TextStyle(color: kSub, fontSize: 12.5)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                text: '关闭鼠标加速',
                primary: true,
                onPressed: _mouseKnown ? () => _setMouseAccel(false) : null,
              ),
              AppButton(
                text: '开启鼠标加速',
                onPressed: _mouseKnown ? () => _setMouseAccel(true) : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(_mouseStatus, style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _dnsCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DNS 测速（Ping 延迟）', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('测试常用公共 DNS 的 ping 平均延迟（各 3 次），仅测速，不修改系统 DNS 设置。',
              style: TextStyle(color: kSub, fontSize: 12.5)),
          const SizedBox(height: 10),
          AppButton(
            text: _dnsTesting ? '测速中…' : '开始测速',
            primary: true,
            onPressed: _dnsTesting ? null : _doDnsTest,
          ),
          if (_dnsList.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final d in _dnsList)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(width: 96, child: Text(d.name, style: const TextStyle(fontSize: 13))),
                    SizedBox(
                      width: 112,
                      child: Text(
                        d.ip,
                        style: const TextStyle(color: kSub, fontSize: 12, fontFamily: 'Consolas'),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        d.received == 0
                            ? '不可达'
                            : '平均 ${d.avgMs.toStringAsFixed(0)} ms（收到 ${d.received}/3）',
                        style: TextStyle(color: d.received == 0 ? kWarn : kSub, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _cleanCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('系统清理', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('清理临时文件（仅删除 1 天前的文件，占用中的自动跳过），或刷新 DNS 缓存。',
              style: TextStyle(color: kSub, fontSize: 12.5)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                text: _cleaning ? '清理中…' : '清理临时文件',
                icon: Icons.cleaning_services_outlined,
                onPressed: _cleaning ? null : _cleanTemp,
              ),
              AppButton(text: '刷新 DNS 缓存', icon: Icons.dns_outlined, onPressed: _doFlushDns),
            ],
          ),
          if (_cleanStatus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_cleanStatus, style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _procCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('进程管理（内存占用 Top 12）',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const Spacer(),
              AppButton(
                text: '刷新',
                small: true,
                icon: Icons.refresh_rounded,
                onPressed: _procsLoading ? null : _loadProcs,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_procsLoading && _procs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(10),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          for (final p in _procs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text('${p.pid}', style: const TextStyle(color: kSub, fontSize: 12)),
                  ),
                  SizedBox(
                    width: 88,
                    child: Text(
                      '${p.mb.toStringAsFixed(1)} MB',
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: kSub, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppButton(text: '结束', small: true, onPressed: () => _endProc(p)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _pingCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('网络延迟测试（ICMP Ping）',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 200,
                child: TextField(
                  controller: _host,
                  decoration: const InputDecoration(hintText: '目标主机'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 96,
                child: _drop<int>(_pingCount, const [10, 20, 50, 100], (v) => '$v 次',
                    (v) => setState(() => _pingCount = v)),
              ),
              const SizedBox(width: 8),
              AppButton(text: '开始测试', primary: true, onPressed: _pinging ? null : _startPing),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _pingSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kSub, fontSize: 12),
                ),
              ),
            ],
          ),
          if (_pingLog.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              constraints: const BoxConstraints(maxHeight: 170),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kInput,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kBorder),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  _pingLog,
                  style: const TextStyle(fontFamily: 'Consolas', fontSize: 11.5, color: kSub, height: 1.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cpuCard() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('CPU 压力测试（多线程满载）',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('时长', style: TextStyle(color: kSub, fontSize: 12.5)),
              const SizedBox(width: 10),
              SizedBox(
                width: 100,
                child: _drop<int>(_cpuSecs, const [30, 60, 120, 300], (v) => '$v 秒',
                    (v) => setState(() => _cpuSecs = v)),
              ),
              const SizedBox(width: 10),
              AppButton(text: '开始压力测试', primary: true, onPressed: _cpuRunning ? null : _startCpu),
              const SizedBox(width: 8),
              AppButton(text: '停止', onPressed: _cpuRunning ? _stopCpu : null),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _cpuProgress,
              minHeight: 8,
              backgroundColor: const Color(0xFF2A303B),
              valueColor: const AlwaysStoppedAnimation(kAccent),
            ),
          ),
          const SizedBox(height: 8),
          Text(_cpuStatus, style: const TextStyle(color: kSub, fontSize: 12.5)),
        ],
      ),
    );
  }
}
