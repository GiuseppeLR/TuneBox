import 'package:flutter/material.dart';
import 'theme.dart';

Future<void> showThemeDialog(BuildContext context) {
  return showDialog<void>(context: context, builder: (_) => const _ThemeDialog());
}

class _ThemeDialog extends StatelessWidget {
  const _ThemeDialog();

  Widget _row(AppThemeDef t) {
    final selected = t.id == gThemeId;
    final p = t.palette;
    final swatches = <Color>[p.bg, p.panelHi, p.accent, p.text];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected ? kSelectedBg : kPanelHi,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => applyThemeAndPersist(t.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                for (final c in swatches)
                  Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: kBorder),
                    ),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.name,
                    style: TextStyle(color: kText, fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
                if (selected) Icon(Icons.check_circle_rounded, color: kAccent, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.palette_outlined, size: 20, color: kAccent),
          const SizedBox(width: 8),
          const Text('界面主题', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('点击即可切换，立即生效并记住选择（切换后回到首页）。', style: TextStyle(color: kSub, fontSize: 12.5)),
            const SizedBox(height: 10),
            for (final t in kAppThemes) _row(t),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
      ],
    );
  }
}
