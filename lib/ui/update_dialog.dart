import 'dart:io';
import 'package:flutter/material.dart';
import '../markdown_view.dart';
import '../native.dart';
import '../update_check.dart';
import '../update_installer.dart';
import 'theme.dart';

Future<void> showUpdateDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _UpdateDialog(),
  );
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog();

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _loading = true;
  UpdateResult? _result;
  UpdateAsset? _asset;
  int _phase = 0; // 0 查看说明 / 1 下载中 / 2 解压中 / 3 已就绪 / 4 失败
  double _progress = 0;
  int _received = 0;
  int _total = 0;
  String _status = '';
  String? _stageDir;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() {
      _loading = true;
      _phase = 0;
      _status = '';
      _stageDir = null;
    });
    final r = await checkForUpdates();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _result = r;
      _asset = pickWindowsAsset(r.assets);
    });
  }

  Future<void> _startInstall() async {
    final a = _asset;
    if (a == null) return;
    setState(() {
      _phase = 1;
      _progress = 0;
      _received = 0;
      _total = a.size;
      _status = '正在下载 ${a.name}…';
    });
    final dl = await downloadReleaseAsset(a, (received, total) {
      if (!mounted) return;
      setState(() {
        _received = received;
        if (total > 0) _total = total;
        _progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0;
      });
    });
    if (!mounted) return;
    if (!dl.ok) {
      setState(() {
        _phase = 4;
        _status = dl.error;
      });
      return;
    }
    setState(() {
      _phase = 2;
      _progress = 1;
      _status = '下载完成，正在解压…';
    });
    final stage = await prepareUpdateStaging(a.name);
    if (!mounted) return;
    if (stage == null) {
      setState(() {
        _phase = 4;
        _status = '解压失败或更新包不完整。';
      });
      return;
    }
    setState(() {
      _phase = 3;
      _stageDir = stage;
      _status = '更新包已下载并解压完成。点击「重启并安装更新」后：应用会退出 → 自动覆盖文件 → 重新打开新版。';
    });
  }

  Future<void> _restartAndInstall() async {
    final stage = _stageDir;
    if (stage == null) return;
    final r = await launchUpdateHelper(stage);
    if (!r.ok) {
      if (mounted) {
        setState(() {
          _phase = 4;
          _status = r.error;
        });
      }
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    exit(0);
  }

  String _fmtDate(String iso) {
    if (iso.length >= 10) return iso.substring(0, 10);
    return iso;
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final hasNew = r != null && r.ok && r.hasNew;
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.system_update_alt_rounded, size: 20, color: kAccent),
          const SizedBox(width: 8),
          const Text('检查更新', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const Spacer(),
          if (hasNew)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text('v${r.latest} 可用',
                  style: TextStyle(color: kAccent, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      content: SizedBox(width: 760, height: 520, child: _content(r)),
      actions: _actions(r),
    );
  }

  Widget _content(UpdateResult? r) {
    if (_loading) {
      return Row(
        children: [
          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
          Text('正在访问 GitHub…', style: TextStyle(color: kSub, fontSize: 13)),
        ],
      );
    }
    if (r == null) return const SizedBox.shrink();
    if (!r.ok || !r.hasNew) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.message, style: TextStyle(fontSize: 13, height: 1.5, color: r.ok ? kText : kWarn)),
            const SizedBox(height: 14),
            Text('当前版本：v$kAppVersion', style: TextStyle(color: kSub, fontSize: 12)),
            const SizedBox(height: 4),
            SelectableText(kGithubUrl, style: TextStyle(color: kFaint, fontSize: 11.5)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('发现新版本 v${r.latest}',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kText)),
        const SizedBox(height: 3),
        Text(
          '${r.releaseName.isEmpty ? '' : '${r.releaseName}  ·  '}${_fmtDate(r.publishedAt)}  ·  当前版本 v$kAppVersion',
          style: TextStyle(color: kSub, fontSize: 12),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            decoration: BoxDecoration(
              color: kInput,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kBorder),
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: buildMarkdown(context, r.body.trim().isEmpty ? '（该 Release 没有说明）' : r.body),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _progressArea(r),
      ],
    );
  }

  Widget _progressArea(UpdateResult r) {
    final a = _asset;
    final sizeTxt = _total > 0
        ? '${(_received / 1048576).toStringAsFixed(1)} / ${(_total / 1048576).toStringAsFixed(1)} MB'
        : '';
    final parts = <Widget>[];
    if (_phase == 0) {
      parts.add(Text(
        a == null
            ? '该 Release 没有可用的 Windows 更新包，请到发布页手动下载。'
            : '更新包：${a.name}${a.size > 0 ? '（${(a.size / 1048576).toStringAsFixed(1)} MB）' : ''}',
        style: TextStyle(color: kSub, fontSize: 12.5),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ));
    } else if (_phase == 1) {
      parts.add(ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: _progress > 0 ? _progress : null,
          minHeight: 8,
          backgroundColor: kBtnBg,
          valueColor: AlwaysStoppedAnimation(kAccent),
        ),
      ));
      parts.add(const SizedBox(height: 6));
      parts.add(Text('${(_progress * 100).toStringAsFixed(0)}%   $sizeTxt',
          style: TextStyle(color: kSub, fontSize: 12)));
    } else if (_phase == 2) {
      parts.add(ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          minHeight: 8,
          backgroundColor: kBtnBg,
          valueColor: AlwaysStoppedAnimation(kAccent),
        ),
      ));
      parts.add(const SizedBox(height: 6));
    }
    if (_phase >= 1) {
      parts.add(Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(_status,
            style: TextStyle(color: _phase == 4 ? kWarn : kSub, fontSize: 12.5, height: 1.4)),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: parts);
  }

  List<Widget> _actions(UpdateResult? r) {
    final hasNew = r != null && r.ok && r.hasNew;
    final acts = <Widget>[];
    if (!_loading && r != null) {
      if (hasNew && _phase == 0) {
        if (_asset != null) {
          acts.add(FilledButton.icon(
            onPressed: _startInstall,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('下载并安装'),
          ));
        }
        if (r.url != null) {
          acts.add(TextButton(
            onPressed: () => WinNative.shellExecute('open', r.url!),
            child: const Text('打开发布页'),
          ));
        }
      } else if (_phase == 3) {
        acts.add(FilledButton.icon(
          onPressed: _restartAndInstall,
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: const Text('重启并安装更新'),
        ));
      }
    }
    if (_loading || _phase == 0 || _phase == 3 || _phase == 4) {
      if (!_loading) {
        acts.add(TextButton(onPressed: _check, child: const Text('重新检查')));
      }
      acts.add(FilledButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')));
    }
    return acts;
  }
}
