import 'package:flutter/material.dart';

const kBg = Color(0xFF15181E);
const kPanel = Color(0xFF1F232B);
const kPanelHi = Color(0xFF262C37);
const kBorder = Color(0xFF303743);
const kText = Color(0xFFEEF1F6);
const kSub = Color(0xFF98A2B3);
const kAccent = Color(0xFF4F8CFF);
const kOk = Color(0xFF56C482);
const kWarn = Color(0xFFF0A642);
const kInput = Color(0xFF151920);

ThemeData buildDarkTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: kBg,
    fontFamily: 'Microsoft YaHei UI',
    colorScheme: const ColorScheme.dark(
      primary: kAccent,
      surface: kPanel,
      onSurface: kText,
      error: Color(0xFFE5484D),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: kText, displayColor: kText),
    dividerColor: kBorder,
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: kPanelHi, borderRadius: BorderRadius.circular(6)),
      textStyle: const TextStyle(color: kText, fontSize: 12),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white.withValues(alpha: 0.18)),
      radius: const Radius.circular(8),
      thickness: WidgetStateProperty.all(8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kInput,
      hintStyle: const TextStyle(color: Color(0xFF6B7688), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kAccent),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: kPanel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: kPanelHi,
      contentTextStyle: TextStyle(color: kText, fontSize: 13),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// 圆角按钮（主按钮 / 次按钮）。
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool primary;
  final bool small;
  final IconData? icon;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.primary = false,
    this.small = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bg = !enabled
        ? const Color(0xFF232833)
        : (primary ? kAccent : const Color(0xFF2A303B));
    final fg = !enabled ? const Color(0xFF5F6B7C) : (primary ? Colors.white : kText);
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          hoverColor: Colors.white.withValues(alpha: 0.06),
          child: Padding(
            padding: small
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: small ? 14 : 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  text,
                  style: TextStyle(
                    color: fg,
                    fontSize: small ? 12 : 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 药丸形页签 / 筛选按钮。
class PillTab extends StatelessWidget {
  final String text;
  final bool active;
  final VoidCallback onTap;

  const PillTab({super.key, required this.text, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? kAccent : const Color(0xFF232833),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
            text,
            style: TextStyle(
              color: active ? Colors.white : kSub,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// 深色圆角卡片。
class PanelCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const PanelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      padding: padding,
      child: child,
    );
  }
}

/// 药丸小标签。
class Tag extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;

  const Tag({super.key, required this.text, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// 状态标签：已找到 / 未找到 / 内置。
Tag statusTagFor(bool found, bool builtin) {
  if (builtin) return const Tag(text: '内置', color: Color(0xFF8FB4FF), bg: Color(0xFF20304F));
  if (found) return Tag(text: '已找到', color: kOk, bg: const Color(0xFF1C3A2E));
  return const Tag(text: '未找到', color: kWarn, bg: Color(0xFF3E321C));
}

/// 小提示条。
void showSnack(BuildContext context, String message) {
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 3)));
}
