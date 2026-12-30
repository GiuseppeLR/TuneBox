import 'package:flutter/material.dart';
import '../models.dart';
import '../shell_ops.dart';
import '../system_probe.dart';
import 'theme.dart';

class StartupDialog extends StatefulWidget {
  StartupDialog({super.key});

  @override
  State<StartupDialog> createState() => _StartupDialogState();
}

class _StartupDialogState extends State<StartupDialog> {
  List<StartupEntry> _all = [];
  bool _loading = true;
  String _filter = 'all';
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final l = await SystemProbe.startupEntries();
    if (!mounted) return;
    setState(() {
      _all = l;
      _loading = false;
    });
  }

  Future<void> _copyAll() async {
    final sb = StringBuffer();
    for (final e in _all) {
      sb.writeln('${e.name}  |  ${e.source}  |  ${e.command}');
    }
    await copyToClipboard(sb.toString());
    if (mounted) showSnack(context, '已复制全部启动项');
  }

  Color _sourceColor(StartupEntry e) {
    if (e.isFolder) return kOk;
    if (e.source.startsWith('HKCU')) return kTagBlueFg;
    return kTagPurpleFg;
  }

  Color _sourceBg(StartupEntry e) {
    if (e.isFolder) return kOkBg;
    if (e.source.startsWith('HKCU')) return kTagBlueBg;
    return kTagPurpleBg;
  }

  Widget _row(StartupEntry e) {
    final color = _sourceColor(e);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              e.isFolder ? Icons.folder_outlined : Icons.memory_rounded,
              size: 18,
              color: color,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2),
                Text(
                  e.command,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: kFaint3,
                    fontSize: 11.5,
                    fontFamily: 'Consolas',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          Tag(text: e.source, color: color, bg: _sourceBg(e)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final list = _all.where((e) {
      if (_filter == 'reg' && e.isFolder) return false;
      if (_filter == 'folder' && !e.isFolder) return false;
      if (q.isNotEmpty) {
        final hay = '${e.name} ${e.source} ${e.command}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
    final reg = _all.where((e) => !e.isFolder).length;
    final fold = _all.length - reg;

    return Dialog(
      insetPadding: EdgeInsets.all(24),
      child: SizedBox(
        width: 980,
        height: 640,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('开机启动项', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: kSub),
                    tooltip: '关闭',
                  ),
                ],
              ),
              SizedBox(height: 2),
              Text(
                '共 ${_all.length} 项 · 注册表 $reg 项 · 启动文件夹 $fold 项（只读查看，不修改任何启动项）',
                style: TextStyle(color: kSub, fontSize: 12),
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  PillTab(text: '全部 ${_all.length}', active: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
                  SizedBox(width: 8),
                  PillTab(text: '注册表 $reg', active: _filter == 'reg', onTap: () => setState(() => _filter = 'reg')),
                  SizedBox(width: 8),
                  PillTab(text: '启动文件夹 $fold', active: _filter == 'folder', onTap: () => setState(() => _filter = 'folder')),
                  Spacer(),
                  SizedBox(
                    width: 240,
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: '搜索名称 / 来源 / 命令',
                        prefixIcon: Icon(Icons.search, size: 18, color: kFaint),
                        prefixIconConstraints: BoxConstraints(minWidth: 34, minHeight: 24),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Divider(height: 1, color: kBorder),
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(strokeWidth: 2.5))
                    : (list.isEmpty
                        ? Center(
                            child: Text(
                              _all.isEmpty ? '未发现开机启动项。' : '没有匹配的启动项。',
                              style: TextStyle(color: kSub),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.symmetric(vertical: 4),
                            itemCount: list.length,
                            separatorBuilder: (_, __) => Divider(height: 1, color: kDividerSoft),
                            itemBuilder: (context, i) => _row(list[i]),
                          )),
              ),
              SizedBox(height: 6),
              Row(
                children: [
                  AppButton(text: '复制全部', icon: Icons.copy_rounded, onPressed: _all.isEmpty ? null : _copyAll),
                  SizedBox(width: 8),
                  AppButton(text: '刷新', icon: Icons.refresh_rounded, onPressed: _load),
                  Spacer(),
                  AppButton(text: '关闭', primary: true, onPressed: () => Navigator.pop(context)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
