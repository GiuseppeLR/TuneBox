import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'bundled_tools.dart';
import 'catalog.dart';
import 'models.dart';
import 'native.dart';
import 'scanner.dart';
import 'shell_ops.dart';
import 'ui/admin_gate.dart';
import 'ui/builtin_view.dart';
import 'ui/home_view.dart';
import 'ui/system_view.dart';
import 'ui/theme.dart';
import 'ui/tools_view.dart';
import 'ui/tuning_view.dart';
import 'ui/update_dialog.dart';
import 'ui/theme_dialog.dart';
import 'update_check.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  loadThemeId();
  final skipAdmin = args.contains('--dev-skip-admin') ||
      Platform.environment['TUNEBOX_SKIP_ADMIN'] == '1';
  if (!skipAdmin && !WinNative.isElevated()) {
    runApp(AdminGateApp());
    return;
  }
  var initialTab = 0;
  for (final a in args) {
    if (a.startsWith('--tab=')) initialTab = int.tryParse(a.substring(6)) ?? 0;
  }
  runApp(_Root(initialTab: initialTab));
}

/// 根组件：监听主题切换，变化时重建整个应用（重新读取全局调色板）。
class _Root extends StatelessWidget {
  final int initialTab;

  _Root({this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: gThemeTick,
      builder: (context, tick, _) {
        return TuneBoxApp(key: ValueKey('tb-$gThemeId-$tick'), initialTab: initialTab);
      },
    );
  }
}

class TuneBoxApp extends StatelessWidget {
  final int initialTab;

  TuneBoxApp({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '调机工具箱 TuneBox',
      debugShowCheckedModeBanner: false,
      theme: buildDarkTheme(),
      home: HomePage(initialTab: initialTab),
    );
  }
}

class HomePage extends StatefulWidget {
  final int initialTab;

  HomePage({super.key, this.initialTab = 0});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _search = TextEditingController();
  List<ToolItem> _catalog = [];
  late final ToolScanner _scanner;
  late final String _appDir;
  List<ToolState> _states = [];
  String _category = '全部';
  int _tab = 0;
  String? _selectedId;
  bool _scanning = false;
  bool _loaded = false;
  bool _expert = false;
  bool _updateAvailable = false;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 4);
    _appDir = appDirPath();
    _scanner = ToolScanner(_appDir);
    try {
      final f = File(p.join(_appDir, 'data', 'ui-mode.txt'));
      if (f.existsSync() && f.readAsStringSync().trim() == 'expert') _expert = true;
    } catch (_) {}
    if (_tab >= 3) _expert = true;
    _init();
    // 启动 3 秒后静默检查一次更新；只有发现新版本才提示（失败/已最新不打扰）。
    Future<void>.delayed(Duration(seconds: 3), _autoCheckUpdate);
  }

  Future<void> _autoCheckUpdate() async {
    if (!mounted) return;
    final r = await checkForUpdates();
    if (!mounted) return;
    if (r.ok && r.hasNew) {
      setState(() => _updateAvailable = true);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text('发现新版本 v${r.latest}'),
          duration: Duration(seconds: 12),
          action: SnackBarAction(
            label: '查看',
            onPressed: () {
              if (!context.mounted) return;
              setState(() => _updateAvailable = false);
              showUpdateDialog(context);
            },
          ),
        ),
      );
    }
  }

  void _openUpdateDialog() {
    if (_updateAvailable) setState(() => _updateAvailable = false);
    showUpdateDialog(context);
  }

  void _saveMode() {
    try {
      final f = File(p.join(_appDir, 'data', 'ui-mode.txt'));
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(_expert ? 'expert' : 'simple');
    } catch (_) {}
  }

  void _setExpert(bool v) {
    if (_expert == v) return;
    setState(() {
      _expert = v;
      if (!_expert && _tab > 2) _tab = 0;
    });
    _saveMode();
  }

  /// 首页「进入专家模式」：打开专家模式并直接跳到第一个专家页签（内置工具）。
  void _enterExpert() {
    setState(() {
      _expert = true;
      _tab = 3;
    });
    _saveMode();
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.help_outline_rounded, size: 20, color: kAccent),
            SizedBox(width: 8),
            Text('使用帮助', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('新手三步', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              SizedBox(height: 6),
              Text('1. 在首页点「一键优化」，然后直接启动游戏。', style: TextStyle(fontSize: 13, height: 1.6)),
              Text(
                '2. 想用其它工具：进入「工具库」——已找到的直接点「启动」；没找到的点「内置下载」，或用「指定路径」手动选 exe（也可以把工具放进 exe 旁边的 tools 文件夹后点「扫描本机」）。',
                style: TextStyle(fontSize: 13, height: 1.6),
              ),
              Text(
                '3. 想深入：切到「专家模式」，里面有内置工具（电源计划、计时器、DNS 测速、进程管理、CPU 烤机）和进阶调优（注册表开关、反作弊进程 CPU 限制等，改动前会自动备份原值）。',
                style: TextStyle(fontSize: 13, height: 1.6),
              ),
              SizedBox(height: 10),
              Text(
                '遇到问题先看系统体检，也可以生成诊断报告。不建议新手随意改「进阶调优」里的开关。',
                style: TextStyle(fontSize: 12.5, height: 1.6, color: kSub),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text('知道了')),
        ],
      ),
    );
  }

  Widget _modeChip(String text, bool active, VoidCallback onTap) {
    return Material(
      color: active ? kModeActiveBg : kPillBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Text(
            text,
            style: TextStyle(
              color: active ? kModeActiveFg : kSub,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final cat = await loadCatalog();
    if (!mounted) return;
    setState(() {
      _catalog = cat;
      _loaded = true;
    });
    // 释放内置便携小工具到 <exeDir>\tools（只补缺失文件），随后扫描即可识别。
    try {
      await ensureBundledTools();
    } catch (_) {}
    await _rescan();
  }

  List<String> get _categories {
    final list = <String>['全部'];
    for (final t in _catalog) {
      if (!list.contains(t.category)) list.add(t.category);
    }
    return list;
  }

  Map<String, int> get _counts {
    final m = <String, int>{'全部': _catalog.length};
    for (final t in _catalog) {
      m[t.category] = (m[t.category] ?? 0) + 1;
    }
    return m;
  }

  List<ToolState> get _filtered {
    final q = _search.text.trim().toLowerCase();
    return _states.where((st) {
      if (_category != '全部' && st.item.category != _category) return false;
      if (q.isNotEmpty) {
        final hay = '${st.item.name} ${st.item.category} ${st.item.description} '
                '${st.item.id} ${st.item.exeNames.join(' ')}'
            .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  void _fixSelection() {
    final f = _filtered;
    if (f.isEmpty) {
      _selectedId = null;
    } else if (!f.any((s) => s.item.id == _selectedId)) {
      _selectedId = f.first.item.id;
    }
  }

  Future<void> _rescan() async {
    if (_catalog.isEmpty) return;
    setState(() => _scanning = true);
    List<ToolState> s;
    try {
      s = await _scanner.scan(_catalog);
    } catch (_) {
      s = [];
    }
    if (!mounted) return;
    setState(() {
      _states = s;
      _scanning = false;
      _fixSelection();
    });
  }

  Future<void> _pickPath(ToolItem item) async {
    final r = await pickFileDialogResult();
    if (!mounted) return;
    if (r.error.isNotEmpty) {
      showSnack(context, '选择文件失败：${r.error}');
      return;
    }
    final path = r.path;
    if (path == null || path.isEmpty) return; // 用户取消
    if (!File(path).existsSync()) {
      showSnack(context, '文件不存在：$path');
      return;
    }
    _scanner.setCustomPath(item.id, path);
    _selectedId = item.id;
    await _rescan();
    if (!mounted) return;
    showSnack(context, '已把「${item.name}」的路径设为：$path');
  }

  Future<void> _openToolsDir() async {
    final dir = _scanner.toolsDir;
    try {
      Directory(dir).createSync(recursive: true);
    } catch (_) {}
    final ok = await revealPath(dir, folder: true);
    if (!ok) {
      await copyToClipboard(dir);
      if (mounted) showSnack(context, '未能打开资源管理器，路径已复制：$dir');
    }
  }

  String _statusText() {
    var total = 0, found = 0;
    for (final st in _states) {
      if (st.item.isTool) {
        total++;
        if (st.found) found++;
      }
    }
    if (!_expert) return '已找到 $found / $total 个工具   ·   正在以管理员身份运行';
    return '外部工具已找到 $found / $total   ·   共 ${_states.length} 项（含系统面板）   ·   便携目录：${_scanner.toolsDir}';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    ToolState? selected;
    for (final s in filtered) {
      if (s.item.id == _selectedId) {
        selected = s;
        break;
      }
    }

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(22, 16, 22, 8),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('调机工具箱',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 0.5, height: 1.15)),
                    SizedBox(height: 3),
                    Text('TuneBox · 硬件监控 / 超频压测 / 帧率延迟 / 系统优化',
                        style: TextStyle(color: kSub, fontSize: 12.5)),
                  ],
                ),
                Spacer(),
                if (_tab == 1) ...[
                  SizedBox(
                    width: 260,
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(_fixSelection),
                      decoration: InputDecoration(
                        hintText: '搜索工具 / 用途 / 类别',
                        prefixIcon: Icon(Icons.search, size: 18, color: kFaint),
                        prefixIconConstraints: BoxConstraints(minWidth: 34, minHeight: 24),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  AppButton(
                    text: _scanning ? '扫描中…' : '扫描本机',
                    primary: true,
                    icon: Icons.refresh_rounded,
                    onPressed: _scanning ? null : _rescan,
                  ),
                  SizedBox(width: 8),
                  AppButton(text: '工具目录', icon: Icons.folder_outlined, onPressed: _openToolsDir),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, 2, 22, 10),
            child: Row(
              children: [
                PillTab(text: '首页', active: _tab == 0, onTap: () => setState(() => _tab = 0)),
                SizedBox(width: 8),
                PillTab(text: '工具库', active: _tab == 1, onTap: () => setState(() => _tab = 1)),
                SizedBox(width: 8),
                PillTab(text: '系统体检', active: _tab == 2, onTap: () => setState(() => _tab = 2)),
                if (_expert) ...[
                  SizedBox(width: 8),
                  PillTab(text: '内置工具', active: _tab == 3, onTap: () => setState(() => _tab = 3)),
                  SizedBox(width: 8),
                  PillTab(text: '进阶调优', active: _tab == 4, onTap: () => setState(() => _tab = 4)),
                ],
                Spacer(),
                AppButton(
                  text: '主题',
                  small: true,
                  icon: Icons.palette_outlined,
                  onPressed: () => showThemeDialog(context),
                ),
                SizedBox(width: 6),
                AppButton(text: '使用帮助', small: true, icon: Icons.help_outline_rounded, onPressed: _showHelp),
                SizedBox(width: 6),
                AppButton(
                  text: 'GitHub',
                  small: true,
                  icon: Icons.open_in_new_rounded,
                  onPressed: () => WinNative.shellExecute('open', kGithubUrl),
                ),
                SizedBox(width: 6),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AppButton(
                      text: '检查更新',
                      small: true,
                      icon: Icons.system_update_alt_rounded,
                      onPressed: _openUpdateDialog,
                    ),
                    if (_updateAvailable)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: kRedDot,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(width: 12),
                Text('模式', style: TextStyle(color: kFaint2, fontSize: 11)),
                SizedBox(width: 6),
                _modeChip('简单', !_expert, () => _setExpert(false)),
                SizedBox(width: 6),
                _modeChip('专家', _expert, () => _setExpert(true)),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                HomeView(
                  appDir: _appDir,
                  states: _states,
                  expert: _expert,
                  onGoTab: (i) => setState(() => _tab = i),
                  onExpert: _enterExpert,
                ),
                ToolsView(
                  filtered: filtered,
                  categories: _categories,
                  categoryCounts: _counts,
                  category: _category,
                  selected: selected,
                  loaded: _loaded,
                  onCategory: (c) => setState(() {
                    _category = c;
                    _fixSelection();
                  }),
                  onSelect: (st) => setState(() => _selectedId = st.item.id),
                  onPickPath: _pickPath,
                  onRescan: _rescan,
                ),
                SystemView(appDir: _appDir, states: _states),
                if (_expert) BuiltinView(),
                if (_expert) TuningView(),
              ],
            ),
          ),
          Container(
            height: 34,
            padding: EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: kPanelHi)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _statusText(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: kSub, fontSize: 11.5),
                  ),
                ),
                SizedBox(width: 12),
                Text('需要管理员权限运行',
                    style: TextStyle(color: kFaint2, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
