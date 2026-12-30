import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models.dart';
import 'theme.dart';

/// 内置下载：在程序内直接运行 winget install，实时显示输出，完成后回调（重新扫描工具）。
class WingetInstallDialog extends StatefulWidget {
  final ToolItem item;
  final Future<void> Function() onDone;

  const WingetInstallDialog({super.key, required this.item, required this.onDone});

  @override
  State<WingetInstallDialog> createState() => _WingetInstallDialogState();
}

class _WingetInstallDialogState extends State<WingetInstallDialog> {
  final StringBuffer _log = StringBuffer();
  final ScrollController _scroll = ScrollController();
  Process? _proc;
  bool _done = false;
  int? _code;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _scroll.dispose();
    if (!_done) {
      try {
        _proc?.kill();
      } catch (_) {}
    }
    super.dispose();
  }

  void _append(String s) {
    if (!mounted || s.isEmpty) return;
    setState(() => _log.write(s));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _cancel() async {
    final p = _proc;
    if (p != null) {
      try {
        await Process.run('taskkill.exe', ['/PID', '${p.pid}', '/T', '/F']);
      } catch (_) {}
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _start() async {
    final cmd = 'chcp 65001>nul & ${widget.item.wingetCommand}';
    _append('> $cmd\n\n');
    try {
      final p = await Process.start('cmd.exe', ['/c', cmd]);
      _proc = p;
      p.stdout.transform(utf8.decoder).listen(_append, onError: (_) {});
      p.stderr.transform(utf8.decoder).listen(_append, onError: (_) {});
      final code = await p.exitCode;
      if (!mounted) return;
      _append('\n[退出码 $code]\n');
      setState(() {
        _done = true;
        _code = code;
        _failed = code != 0;
      });
      try {
        await widget.onDone();
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      _append('\n启动失败：$e\n');
      setState(() {
        _done = true;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _done,
      child: AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.download_rounded, size: 20, color: kAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '内置下载：${widget.item.name}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 640,
          height: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item.wingetCommand,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Consolas', fontSize: 11.5, color: kSub),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: kInput,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kBorder),
                  ),
                  child: SingleChildScrollView(
                    controller: _scroll,
                    child: SelectableText(
                      _log.toString(),
                      style: const TextStyle(
                        fontFamily: 'Consolas',
                        fontSize: 12,
                        color: kSub,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (!_done)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  if (!_done) const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _done
                          ? (_failed
                              ? '下载 / 安装未成功（退出码 ${_code ?? '-'}）'
                              : '下载 / 安装完成，已重新扫描工具')
                          : '正在通过 winget 下载并安装，请稍候…',
                      style: TextStyle(
                        color: _done ? (_failed ? kWarn : kOk) : kSub,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          if (!_done)
            TextButton(
              onPressed: _cancel,
              child: const Text('停止并关闭'),
            )
          else
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('关闭'),
            ),
        ],
      ),
    );
  }
}

Future<void> showWingetInstallDialog(
    BuildContext context, ToolItem item, Future<void> Function() onDone) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => WingetInstallDialog(item: item, onDone: onDone),
  );
}
