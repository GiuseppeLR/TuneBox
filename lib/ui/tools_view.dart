import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../models.dart';
import '../native.dart';
import '../ps.dart';
import '../shell_ops.dart';
import 'install_dialog.dart';
import 'theme.dart';

Future<void> launchTool(BuildContext context, ToolState st, {bool asAdmin = false}) async {
  final item = st.item;
  try {
    if (item.isSpecial) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('创建系统还原点'),
          content: const Text('将调用 Windows 系统保护创建还原点（需系统盘已开启「系统保护」，否则会失败）。\n继续？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消', style: TextStyle(color: kSub)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('继续'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      final r = await createRestorePoint();
      if (context.mounted) showSnack(context, r.message);
      return;
    }

    if (item.isPanel) {
      final cmd = item.command.toLowerCase();
      if (cmd == 'explorer.exe') {
        if (item.args == 'shell:startup') {
          final appData = Platform.environment['APPDATA'];
          if (appData != null) {
            final dir = p.join(appData, 'Microsoft', 'Windows', 'Start Menu', 'Programs', 'Startup');
            if (!await revealPath(dir, folder: true)) {
              await copyToClipboard(dir);
              if (context.mounted) showSnack(context, '路径已复制到剪贴板：$dir');
            }
          }
          return;
        }
        if (item.args.startsWith('ms-settings:')) {
          WinNative.shellExecute('open', item.args);
          return;
        }
      }
      WinNative.shellExecute('open', item.command, params: item.args.isEmpty ? null : item.args);
      return;
    }

    final path = st.path;
    if (!st.found || path == null || !File(path).existsSync()) {
      if (context.mounted) showSnack(context, '找不到程序文件');
      return;
    }
    if (asAdmin) {
      final ok = WinNative.shellExecute('runas', path, directory: p.dirname(path));
      if (!ok && context.mounted) showSnack(context, '提权启动失败或已取消');
      return;
    }
    final ext = p.extension(path).toLowerCase();
    if (ext == '.ps1') {
      await Process.start(
        powershellExe(),
        ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path],
        workingDirectory: p.dirname(path),
        mode: ProcessStartMode.detached,
      );
    } else if (ext == '.bat' || ext == '.cmd') {
      await Process.start(
        'cmd.exe',
        ['/c', path],
        workingDirectory: p.dirname(path),
        mode: ProcessStartMode.detached,
      );
    } else {
      await Process.start(
        path,
        const [],
        workingDirectory: p.dirname(path),
        mode: ProcessStartMode.detached,
      );
    }
  } catch (e) {
    if (context.mounted) showSnack(context, '启动失败：$e');
  }
}

Future<void> openSite(BuildContext context, ToolItem item) async {
  final u = item.url;
  if (u.isEmpty) return;
  final uri = Uri.tryParse(u);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return;
  WinNative.shellExecute('open', u);
}

Future<void> copyWinget(BuildContext context, ToolItem item) async {
  final cmd = item.wingetCommand;
  if (cmd.isEmpty) return;
  await copyToClipboard(cmd);
  if (context.mounted) showSnack(context, '已复制到剪贴板：$cmd');
}

Future<void> locateFile(BuildContext context, ToolState st) async {
  final path = st.path;
  if (path == null || path.isEmpty || !File(path).existsSync()) return;
  final ok = await revealPath(path);
  if (!ok) {
    await copyToClipboard(path);
    if (context.mounted) showSnack(context, '未能让资源管理器显示该文件，路径已复制：$path');
  }
}

class ToolsView extends StatelessWidget {
  final List<ToolState> filtered;
  final List<String> categories;
  final Map<String, int> categoryCounts;
  final String category;
  final ToolState? selected;
  final bool loaded;
  final ValueChanged<String> onCategory;
  final ValueChanged<ToolState> onSelect;
  final Future<void> Function(ToolItem) onPickPath;
  final Future<void> Function() onRescan;

  const ToolsView({
    super.key,
    required this.filtered,
    required this.categories,
    required this.categoryCounts,
    required this.category,
    required this.selected,
    required this.loaded,
    required this.onCategory,
    required this.onSelect,
    required this.onPickPath,
    required this.onRescan,
  });

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2.5));
    }
    return Row(
      children: [
        SizedBox(
          width: 200,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            itemCount: categories.length,
            itemBuilder: (context, i) {
              final name = categories[i];
              final active = name == category;
              final count = categoryCounts[name] ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Material(
                  color: active ? const Color(0xFF22345F) : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onCategory(name),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: active ? Colors.white : kSub,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          Text(
                            '$count',
                            style: TextStyle(
                              color: active ? const Color(0xFF7FB0FF) : const Color(0xFF5F6B7C),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const VerticalDivider(width: 1, color: kBorder),
        Expanded(
          child: Column(
            children: [
              Expanded(child: _buildList(context)),
              _buildDetail(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList(BuildContext context) {
    const headStyle = TextStyle(color: Color(0xFF6B7688), fontSize: 12, fontWeight: FontWeight.w600);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: const Row(
            children: [
              SizedBox(width: 66, child: Text('状态', style: headStyle)),
              SizedBox(width: 10),
              SizedBox(width: 220, child: Text('工具', style: headStyle)),
              SizedBox(width: 10),
              SizedBox(width: 96, child: Text('类别', style: headStyle)),
              Expanded(child: Text('用途', style: headStyle)),
            ],
          ),
        ),
        const Divider(height: 1, color: kBorder),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('没有匹配的工具。', style: TextStyle(color: kSub)))
              : ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final st = filtered[i];
                    final sel = selected?.item.id == st.item.id;
                    return InkWell(
                      onTap: () => onSelect(st),
                      hoverColor: Colors.white.withValues(alpha: 0.04),
                      child: Container(
                        color: sel
                            ? const Color(0xFF22345F)
                            : (i.isOdd ? const Color(0x08FFFFFF) : Colors.transparent),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 66,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: statusTagFor(st.found, st.builtin),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 220,
                              child: Text(
                                st.item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 96,
                              child: Text(
                                st.item.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: kSub, fontSize: 12.5),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                st.item.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: kSub, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDetail(BuildContext context) {
    final st = selected;
    if (st == null) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: PanelCard(
          padding: EdgeInsets.all(14),
          child: Row(
            children: [Text('从列表中选择一个工具查看详情。', style: TextStyle(color: kSub, fontSize: 12.5))],
          ),
        ),
      );
    }
    final item = st.item;
    final path = st.path;
    final canLocate = item.isTool && st.found && path != null && File(path).existsSync();

    String pathText;
    if (item.isPanel) {
      pathText = '系统内置 · ${item.command}${item.args.isEmpty ? '' : ' ${item.args}'}';
    } else if (item.isSpecial) {
      pathText = '系统内置操作 · Windows 系统保护';
    } else if (st.found) {
      pathText = '路径：$path';
    } else {
      pathText = '未找到 · 可点「打开官网」下载，或「指定路径」指向已有程序（支持 .exe / .bat / .ps1）';
    }

    final launchLabel = item.isPanel ? '打开' : (item.isSpecial ? '执行' : '启动');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: PanelCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    item.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 8),
                Text('· ${item.category}', style: const TextStyle(color: kSub, fontSize: 12.5)),
                if (item.needsAdmin) ...[
                  const SizedBox(width: 8),
                  const Tag(text: '建议管理员', color: kWarn, bg: Color(0xFF3E321C)),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(item.description, style: const TextStyle(color: kSub, fontSize: 12.5)),
            const SizedBox(height: 6),
            Tooltip(
              message: pathText,
              child: Text(
                pathText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF8C98AC), fontSize: 12),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  text: launchLabel,
                  primary: true,
                  icon: Icons.play_arrow_rounded,
                  onPressed: st.found ? () => launchTool(context, st) : null,
                ),
                AppButton(
                  text: '管理员启动',
                  onPressed: item.isTool && st.found ? () => launchTool(context, st, asAdmin: true) : null,
                ),
                AppButton(
                  text: '打开官网',
                  onPressed: item.url.isNotEmpty ? () => openSite(context, item) : null,
                ),
                AppButton(
                  text: item.wingetSource == 'msstore' ? '复制商店命令' : '复制安装命令',
                  onPressed: item.wingetId.isNotEmpty ? () => copyWinget(context, item) : null,
                ),
                AppButton(
                  text: '内置下载',
                  icon: Icons.download_rounded,
                  onPressed: item.wingetId.isNotEmpty
                      ? () => showWingetInstallDialog(context, item, onRescan)
                      : (item.url.isNotEmpty
                          ? () {
                              openSite(context, item);
                              showSnack(context, '该工具没有 winget 源，已打开官网下载页');
                            }
                          : null),
                ),
                AppButton(
                  text: '指定路径',
                  onPressed: item.isTool ? () => onPickPath(item) : null,
                ),
                AppButton(
                  text: '定位文件',
                  icon: Icons.folder_open_outlined,
                  onPressed: canLocate ? () => locateFile(context, st) : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
