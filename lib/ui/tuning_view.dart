import 'dart:io';
import 'package:flutter/material.dart';
import '../builtin.dart';
import '../native.dart';
import '../reg_ops.dart';
import '../shell_ops.dart';
import '../tweaks.dart';
import 'theme.dart';

/// 进阶调优：按 Pavise 的功能清单整合而来的系统级 tweak（带原值备份/恢复）、
/// FSO 按 exe 禁用、GPU MSI 模式、页面文件系统托管、反作弊进程 CPU 核心限制。
class TuningView extends StatefulWidget {
  const TuningView({super.key});

  @override
  State<TuningView> createState() => _TuningViewState();
}

class _TuningViewState extends State<TuningView> {
  Map<String, dynamic> _cur = {};
  bool _loading = true;

  String _fsoStatus = '';

  String _msiGpu = '';
  String _msiState = '读取中…';
  bool _msiLoaded = false;

  String _pfState = '读取中…';
  bool _pfManaged = false;

  List<ProcInfo> _acProcs = [];
  bool _acLoading = false;
  final Set<int> _acCores = {};
  bool _acLowPriority = true;
  String _acStatus = '';

  @override
  void initState() {
    super.initState();
    final n = Platform.numberOfProcessors;
    for (var i = 0; i < n && i < 2; i++) {
      _acCores.add(n - 1 - i);
    }
    _refresh();
    _loadMsi();
    _loadPagefile();
    _loadAc();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final specs = <RegSpec>[];
    for (final t in tweakDefs) {
      for (final d in t.defs) {
        final s = RegSpec(d.path, d.name);
        if (!specs.any((x) => x.key == s.key)) specs.add(s);
      }
    }
    final cur = await readRegValues(specs);
    if (!mounted) return;
    setState(() {
      _cur = cur;
      _loading = false;
    });
  }

  Future<void> _apply(TweakDef t, bool on) async {
    final r = await applyTweak(t, on);
    await _refresh();
    if (!mounted) return;
    showSnack(
      context,
      r.ok
          ? '${t.title}：已执行「${on ? t.onLabel : t.offLabel}」${t.needsReboot ? '（重启后生效）' : ''}'
          : '${t.title} 失败：${r.message}',
    );
  }

  Future<void> _restoreAll() async {
    final r = await restoreAllTweaks();
    await _refresh();
    await _loadMsi();
    await _loadPagefile();
    if (!mounted) return;
    showSnack(context, '已恢复 ${r.done} 项原值${r.failed > 0 ? '，${r.failed} 项失败' : ''}（含已禁用的全屏优化 exe）');
  }

  // ---------------- FSO ----------------

  Future<void> _pickFso() async {
    final res = await pickFileDialogResult();
    if (!mounted) return;
    if (res.error.isNotEmpty) {
      setState(() => _fsoStatus = '选择文件失败：${res.error}');
      return;
    }
    final path = res.path;
    if (path == null || path.isEmpty) return;
    final r = await disableFsoForExe(path);
    if (!mounted) return;
    setState(() => _fsoStatus = r.ok ? '已为以下程序禁用全屏优化：\n$path' : '失败：${r.message}');
    if (r.ok) showSnack(context, '已禁用全屏优化（可用「恢复全部原始值」撤销）');
  }

  // ---------------- MSI ----------------

  Future<void> _loadMsi() async {
    final info = await msiInfo();
    if (!mounted) return;
    setState(() {
      _msiLoaded = true;
      _msiGpu = info.gpu;
      _msiState = info.ok ? info.state : '读取失败';
    });
  }

  Future<void> _setMsi(bool enable) async {
    final r = await setMsi(enable);
    await _loadMsi();
    if (!mounted) return;
    showSnack(context, r.ok ? '已${enable ? '启用' : '禁用'} GPU MSI 模式（需重启生效）' : '设置 MSI 失败：${r.message}');
  }

  // ---------------- 页面文件 ----------------

  Future<void> _loadPagefile() async {
    final r = await pagefileManaged();
    if (!mounted) return;
    setState(() {
      _pfManaged = r.managed;
      _pfState = r.ok ? (r.managed ? '当前：系统托管' : '当前：自定义页面文件') : '读取失败';
    });
  }

  Future<void> _setPfManaged() async {
    final r = await setPagefileManaged();
    await _loadPagefile();
    if (!mounted) return;
    showSnack(context, r.ok ? '页面文件已恢复为系统托管（重启后生效）' : '设置失败：${r.message}');
  }

  // ---------------- 反作弊进程 CPU 限制 ----------------

  Future<void> _loadAc() async {
    setState(() => _acLoading = true);
    final l = await findAntiCheatProcesses();
    if (!mounted) return;
    setState(() {
      _acProcs = l;
      _acLoading = false;
    });
  }

  Future<void> _applyAc(bool limit) async {
    if (_acProcs.isEmpty) {
      showSnack(context, '未发现反作弊进程（先启动游戏/反作弊，再点刷新）');
      return;
    }
    final n = Platform.numberOfProcessors;
    int mask;
    if (limit) {
      if (_acCores.isEmpty) {
        showSnack(context, '请先选择要限制到的逻辑核心');
        return;
      }
      mask = 0;
      for (final c in _acCores) {
        mask |= (1 << c);
      }
    } else {
      mask = n >= 63 ? -1 : ((1 << n) - 1);
    }

    var ok = 0, fail = 0;
    for (final p in _acProcs) {
      final a = WinNative.setProcessAffinityMask(p.pid, mask);
      if (limit && _acLowPriority) {
        WinNative.setProcessPriority(p.pid, 0x4000); // BELOW_NORMAL_PRIORITY_CLASS
      }
      if (a) {
        ok++;
      } else {
        fail++;
      }
    }
    final msg = limit
        ? '已限制 $ok 个反作弊进程到 ${_acCores.length} 个核心${fail > 0 ? '，$fail 个失败（可能受反作弊保护）' : ''}'
        : '已恢复 $ok 个进程到全部核心${fail > 0 ? '，$fail 个失败' : ''}';
    if (!mounted) return;
    setState(() => _acStatus = msg);
    showSnack(context, msg);
  }

  // ---------------- UI ----------------

  Widget _tweakCard(TweakDef t) {
    final on = tweakStateIsOn(t, _cur);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PanelCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          t.title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Tag(
                        text: on ? '已开启' : '未开启',
                        color: on ? kOk : kSub,
                        bg: on ? const Color(0xFF1C3A2E) : const Color(0xFF2A303B),
                      ),
                      if (t.needsReboot) ...[
                        const SizedBox(width: 6),
                        const Tag(text: '需重启', color: kWarn, bg: Color(0xFF3E321C)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(t.desc, style: const TextStyle(color: kSub, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Wrap(
              spacing: 8,
              children: [
                AppButton(
                  text: t.onLabel,
                  small: true,
                  primary: true,
                  onPressed: _loading ? null : () => _apply(t, true),
                ),
                AppButton(
                  text: t.offLabel,
                  small: true,
                  onPressed: _loading ? null : () => _apply(t, false),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _fsoCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PanelCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('全屏优化（FSO，按 exe）', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('为指定游戏 exe 写入 AppCompatFlags\\Layers，禁用全屏优化（独占全屏）；原值会备份。',
                style: TextStyle(color: kSub, fontSize: 12)),
            const SizedBox(height: 10),
            AppButton(
              text: '选择 exe 并禁用全屏优化',
              icon: Icons.folder_open_outlined,
              onPressed: _pickFso,
            ),
            if (_fsoStatus.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(_fsoStatus, style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _msiCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PanelCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('GPU MSI 模式（MSISupported）', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('切换显卡驱动的消息信号中断（MSI）模式；现代驱动默认启用，改动需重启生效。',
                style: TextStyle(color: kSub, fontSize: 12)),
            const SizedBox(height: 8),
            Text(
              _msiLoaded ? '${_msiGpu.isEmpty ? '未找到物理显卡' : _msiGpu} · $_msiState' : '读取中…',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                AppButton(text: '启用 MSI', small: true, primary: true, onPressed: () => _setMsi(true)),
                AppButton(text: '禁用 MSI', small: true, onPressed: () => _setMsi(false)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pfCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PanelCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('页面文件', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('把页面文件恢复为 Windows 系统托管（AutomaticManagedPagefile = True）。',
                style: TextStyle(color: kSub, fontSize: 12)),
            const SizedBox(height: 8),
            Text(_pfState, style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12)),
            const SizedBox(height: 10),
            AppButton(
              text: _pfManaged ? '已是系统托管' : '恢复系统托管',
              small: true,
              primary: !_pfManaged,
              onPressed: _pfManaged ? null : _setPfManaged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _acCard() {
    final n = Platform.numberOfProcessors;
    return PanelCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('反作弊进程 CPU 核心限制', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              AppButton(
                text: '刷新进程',
                small: true,
                icon: Icons.refresh_rounded,
                onPressed: _acLoading ? null : _loadAc,
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '检测正在运行的 ACE / Vanguard / BattlEye / EAC / FACEIT 进程，用 CPU 亲和性把它们限制到指定逻辑核心，'
            '避免反作弊占用过多 CPU（内存占用由进程自身决定，暂不限制；内核驱动不受影响）。',
            style: TextStyle(color: kSub, fontSize: 12),
          ),
          const SizedBox(height: 10),
          if (_acLoading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_acProcs.isEmpty)
            const Text('未发现反作弊进程。', style: TextStyle(color: kSub, fontSize: 12.5))
          else
            for (final p in _acProcs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  '${p.name}  ·  PID ${p.pid}  ·  ${p.mb.toStringAsFixed(1)} MB',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
          const SizedBox(height: 10),
          const Text('限制到以下逻辑核心：', style: TextStyle(color: kSub, fontSize: 12.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < n; i++)
                FilterChip(
                  label: Text('CPU $i', style: TextStyle(fontSize: 12, color: _acCores.contains(i) ? Colors.white : kSub)),
                  selected: _acCores.contains(i),
                  showCheckmark: false,
                  backgroundColor: const Color(0xFF232833),
                  selectedColor: const Color(0xFF22345F),
                  side: const BorderSide(color: kBorder),
                  onSelected: (v) => setState(() {
                    if (v) {
                      _acCores.add(i);
                    } else {
                      _acCores.remove(i);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: _acLowPriority,
                  onChanged: (v) => setState(() => _acLowPriority = v ?? false),
                  activeColor: kAccent,
                  side: const BorderSide(color: kBorder),
                ),
              ),
              const SizedBox(width: 8),
              const Text('同时设为低于正常优先级', style: TextStyle(color: kSub, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                text: '应用核心限制',
                primary: true,
                icon: Icons.speed_outlined,
                onPressed: () => _applyAc(true),
              ),
              AppButton(text: '解除限制（恢复全部核心）', onPressed: () => _applyAc(false)),
            ],
          ),
          if (_acStatus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_acStatus, style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12)),
          ],
          const SizedBox(height: 8),
          const Text('提示：反作弊进程通常在启动游戏后才出现；部分反作弊（内核驱动保护）会拒绝修改，届时会显示失败计数。',
              style: TextStyle(color: Color(0xFF6B7688), fontSize: 11.5)),
        ],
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
          Row(
            children: [
              AppButton(text: '刷新状态', icon: Icons.refresh_rounded, onPressed: _loading ? null : _refresh),
              const SizedBox(width: 8),
              AppButton(text: '恢复全部原始值', icon: Icons.restore_rounded, onPressed: _restoreAll),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  '改动前会自动把原值备份到 data\\tweaks-backup.json；带「需重启」的项在重启后生效。',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFF6B7688), fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final t in tweakDefs) _tweakCard(t),
          _fsoCard(),
          _msiCard(),
          _pfCard(),
          _acCard(),
        ],
      ),
    );
  }
}
