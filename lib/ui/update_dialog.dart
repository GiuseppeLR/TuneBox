import 'package:flutter/material.dart';
import '../native.dart';
import '../update_check.dart';
import 'theme.dart';

Future<void> showUpdateDialog(BuildContext context) {
  return showDialog<void>(context: context, builder: (_) => const _UpdateDialog());
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog();

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _loading = true;
  UpdateResult? _result;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() => _loading = true);
    final r = await checkForUpdates();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _result = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.system_update_alt_rounded, size: 20, color: kAccent),
          SizedBox(width: 8),
          Text('检查更新', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_loading)
              const Row(
                children: [
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('正在访问 GitHub…', style: TextStyle(color: kSub, fontSize: 13)),
                ],
              )
            else
              Text(
                r?.message ?? '',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: r == null ? kSub : (r.ok ? kText : kWarn),
                ),
              ),
            const SizedBox(height: 14),
            Text('当前版本：v$kAppVersion', style: const TextStyle(color: kSub, fontSize: 12)),
            const SizedBox(height: 4),
            const SelectableText(kGithubUrl, style: TextStyle(color: Color(0xFF6B7688), fontSize: 11.5)),
          ],
        ),
      ),
      actions: [
        if (!_loading && r != null && r.url != null)
          TextButton(
            onPressed: () => WinNative.shellExecute('open', r.url!),
            child: const Text('打开发布页'),
          ),
        TextButton(onPressed: _loading ? null : _check, child: const Text('重新检查')),
        FilledButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}
